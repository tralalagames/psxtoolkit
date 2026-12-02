extends Node
## Installed by the disc menu, so running a single example with F6 keeps its usual controls.
const CATALOG = preload("res://examples/demo_disc/catalog.gd")
const RETURN_HOLD := &"psx_disc_return_hold"
const MENU := "res://examples/demo_disc/launcher.tscn"
var selected := 0
var playing := false
var returning := false
var start_held := 0.0

func _ready() -> void:
	if not InputMap.has_action(RETURN_HOLD):
		InputMap.add_action(RETURN_HOLD)
		var binding := InputEventJoypadButton.new()
		binding.device = -1
		binding.button_index = JOY_BUTTON_START
		InputMap.action_add_event(RETURN_HOLD,binding)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)

func play(id: String) -> Error:
	if playing or returning: return ERR_BUSY
	var path := CATALOG.scene_path(id)
	var scene := load(path) as PackedScene
	var profile := CATALOG.save_profile(id)
	if scene == null or profile == null: return ERR_CANT_OPEN
	var error := get_tree().change_scene_to_packed(scene)
	if error != OK: return error
	get_node("/root/PSX").saves.start_new_game(profile)
	playing = true
	start_held = 0.0
	set_process(true)
	return OK

func _input(event: InputEvent) -> void:
	if playing and event is InputEventKey and event.keycode == KEY_F1 and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		return_to_disc()

func _process(delta: float) -> void:
	if returning: return
	if Input.is_action_pressed(RETURN_HOLD):
		start_held += delta
		if start_held >= 1.0: return_to_disc()
	else: start_held = 0.0

func return_to_disc() -> void:
	if not playing or returning: return
	returning = true
	var psx := get_node("/root/PSX")
	# Let atomic loads and fades finish with their scene and actor still alive.
	if psx.saves.menu.is_open and not psx.saves.busy: psx.saves.menu.close()
	get_tree().paused = false
	while psx.saves.busy or psx.transitions.busy or psx.stages.busy:
		await get_tree().process_frame
	if psx.running or psx._item_busy:
		psx.cancel()
		while psx.running or psx._item_busy: await get_tree().process_frame
	if psx.saves.menu.is_open: psx.saves.menu.close()
	psx.rpg.leave_battle()
	psx._cancelled = false
	psx.player_locked = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var error := get_tree().change_scene_to_file(MENU)
	if error == OK:
		playing = false
		set_process(false)
	else: push_error("Could not return to the demo disc: " + error_string(error))
	returning = false
