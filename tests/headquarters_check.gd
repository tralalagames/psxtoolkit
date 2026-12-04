extends SceneTree

const BASE := "res://examples/action_rpg/headquarters/"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func check(ok: bool, description: String) -> void:
	print("PASS " if ok else "FAIL ", description)
	if not ok: failures += 1

func press(key: StringName) -> void:
	var input := InputEventAction.new()
	input.action = key
	input.pressed = true
	root.push_input(input)
	input.pressed = false
	root.push_input(input)

func travel(marker: String) -> void:
	var player := current_scene.get_node("Player")
	player.position = current_scene.get_node(marker).position
	await frames(3)
	press(&"sh_interact")
	await scene_changed
	await frames(30)

func run() -> void:
	var director := root.get_node("PSX")
	director.saves.storage_root = "res://.godot/hq-test-" + str(Time.get_ticks_usec())
	change_scene_to_file(BASE + "vestibule.tscn")
	await scene_changed
	await frames(12)
	var player := current_scene.get_node("Player")
	var start: Vector3 = player.position
	Input.action_press("sh_right")
	await frames(20)
	Input.action_release("sh_right")
	check(player.position.distance_to(start) > .3, "Keiko moves on the vestibule floor")
	player.position = current_scene.get_node("ReaderUse").position + Vector3(0,0,.48)
	await frames(4)
	press(&"sh_interact")
	check("17:00" in current_scene.display.hint.text, "Reader rejects retired badge")
	await travel("LobbyDoor")
	check(current_scene.chapter_room == 1, "Public lift route enters the street lobby")
	check(not current_scene.get_node("ServiceDoor").activate(current_scene.get_node("Player")), "Service access follows the false order")
	current_scene.get_node("Player").position = current_scene.get_node("Talk").position
	await frames(6)
	check(current_scene.movie.playing and director.player_locked, "Crossing the partner mark starts dialogue")
	await frames(580)
	check(root.get_camera_3d() == current_scene.get_node("DialogueCamera") and current_scene.movie.beat == 3, "Broadcast cuts to speaker")
	await frames(875)
	check(director.get_flag(current_scene.LOCKDOWN) and not director.player_locked and current_scene.curtain.position.y < .01, "Cinematic seals the lobby and restores control")
	await travel("ServiceDoor")
	check(current_scene.chapter_room == 2, "East door enters service bay")
	check(not current_scene.get_node("StreetExit").activate(current_scene.get_node("Player")), "Street exit requires manual release")
	current_scene.get_node("Player").position = current_scene.get_node("WheelUse").position + Vector3(0,0,.45)
	await frames(4)
	press(&"sh_interact")
	await frames(155)
	check(director.get_flag(current_scene.RELEASED) and not director.player_locked, "Wheel releases shutter")
	await travel("LobbyReturn")
	await frames(410)
	check(current_scene.curtain.position.y > 2.5 and not current_scene.get_node("Passenger").visible, "Civilians leave through the open street doors")
	await travel("ServiceDoor")
	await travel("StreetExit")
	check(current_scene.scene_file_path.ends_with("/forecourt.tscn"), "Street stairs open onto the station crossing")
	director.set_flag(&"final_broadcast:hq_order",false)
	change_scene_to_file(BASE + "street_lobby.tscn")
	await scene_changed
	current_scene.get_node("Player").position = current_scene.get_node("Talk").position
	await frames(30)
	press(&"ui_accept")
	check(director.get_flag(current_scene.LOCKDOWN) and not director.player_locked, "Skipping the cinematic restores the same lockdown state")
	unload_current_scene()
	await create_timer(.25).timeout
	print("Headquarters failures: ", failures)
	quit(1 if failures else 0)
