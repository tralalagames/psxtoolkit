extends SceneTree

const CATALOG = preload("res://examples/demo_disc/catalog.gd")
const MENU := "res://examples/demo_disc/launcher.tscn"
var checks := 0
var failures := 0
var psx: Node

func _initialize() -> void: run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ",message)

func frames(count: int) -> void:
	for i in count: await physics_frame

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	root.push_input(event,true)

func pad(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	root.push_input(event,true)

func run() -> void:
	change_scene_to_file(MENU)
	await scene_changed
	await frames(2)
	psx = root.get_node("PSX")
	psx.saves.storage_root = "user://disc-check-" + str(Time.get_ticks_usec())
	var session := root.get_node("DiscSession")
	var ids := CATALOG.entries()
	check(ids.size() == PSXGameDefinition.GENRES.size()+1,"All template types and the bonus prototype")
	for genre: String in PSXGameDefinition.GENRES:
		check(ids.count(genre) == 1,genre + " has one disc entry")
	key(KEY_LEFT,true)
	key(KEY_LEFT,false)
	check(session.selected == ids.size()-1,"Keyboard wraps to the bonus entry")
	pad(JOY_BUTTON_DPAD_RIGHT,true)
	pad(JOY_BUTTON_DPAD_RIGHT,false)
	check(session.selected == 0,"D-pad wraps to the first game")
	for i in ids.size():
		var id := ids[i]
		current_scene.select(i)
		check(current_scene.cover.texture != null and current_scene.cover.texture.get_width() > 0,id + " illustrated card")
		check(current_scene.title_label.text == CATALOG.NOTES[id][0],id + " selection details")
		pad(JOY_BUTTON_A,true)
		pad(JOY_BUTTON_A,false)
		await scene_changed
		await frames(7)
		if id == "action_rpg": check(root.content_scale_size == Vector2i(852,480),"Final Broadcast doubles the render dimensions")
		check(current_scene.scene_file_path == CATALOG.scene_path(id),id + " launches its entry")
		check(psx.saves.profile.game_id == CATALOG.save_profile(id).game_id,id + " owns the active save namespace")
		check(not psx.get_flag(&"disc_test"),id + " starts fresh")
		psx.set_flag(&"disc_test",true)
		if id == "stealth_shooter":
			var actor := current_scene.get_node("Player")
			check(psx.saves.save_slot(1,actor,"Disc check").ok,"Demo can save normally")
			check(psx.saves.open_menu(actor,"Disc check"),"Open save terminal before returning")
		if id == "rpg_2d":
			var actor := current_scene.get_node("Player")
			var definition: PSXRPGEncounter = load("res://examples/rpg_2d/encounter_0.tres")
			check(await psx.rpg.start(actor,definition),"Enter a battle owned by the persistent RPG service")
		key(KEY_F1,true)
		key(KEY_F1,false)
		await scene_changed
		await frames(3)
		if id == "action_rpg": check(root.content_scale_size == Vector2i(426,240),"Eject restores the disc resolution")
		check(current_scene.scene_file_path == MENU and session.selected == i,id + " returns to its card")
		check(not paused and not psx.player_locked and not psx.saves.menu.is_open and not psx.rpg.busy,id + " releases overlays and input")
	current_scene.select(ids.find("stealth_shooter"))
	key(KEY_ENTER,true)
	key(KEY_ENTER,false)
	await scene_changed
	await frames(5)
	check(not psx.get_flag(&"disc_test"),"Replay starts a new in-memory run")
	check(psx.saves.inspect_slot(1).status == "ready","Saved slot survives eject and replay")
	var start_button := InputEventJoypadButton.new()
	start_button.button_index = JOY_BUTTON_START
	start_button.pressed = true
	Input.parse_input_event(start_button)
	await frames(15)
	check(session.playing,"A short Start press remains available to the demo")
	await frames(60)
	start_button.pressed = false
	Input.parse_input_event(start_button)
	check(current_scene.scene_file_path == MENU,"Holding Start returns to the cover shelf")
	print("Demo disc checks: ",checks,", failures: ",failures)
	quit(1 if failures else 0)
