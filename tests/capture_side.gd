extends SceneTree
var psx: Node
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX")
	change_scene_to_file("res://examples/timeline/workshop.tscn")
	await scene_changed
	await _capture("workshop")
	var world := load("res://examples/platformer/world.tres") as PSXStageWorld
	await psx.stages.enter(world, world.start)
	await _capture("platformer-map")
	await psx.stages.enter(world, &"meadow")
	for frame in 20: await physics_frame
	await _capture("platformer-stage")
	var actor := current_scene.get_node("Player") as PSXSidePlayer
	actor.position = Vector2(250, 161)
	actor.velocity = Vector2.ZERO
	for frame in 12: await physics_frame
	Input.action_press("pf_jump")
	for frame in 10: await physics_frame
	Input.action_release("pf_jump")
	await _capture("platformer-jump")
	psx.set_flag(world.flag(&"meadow"), true)
	psx.set_flag(world.flag(&"meadow", "secret"), true)
	psx.set_flag(world.flag(&"ridge"), true)
	await psx.stages.return_to_map(world)
	await _capture("platformer-unlocked-map")
	world = load("res://examples/run_and_gun/world.tres")
	await psx.stages.enter(world, &"meadow")
	actor = current_scene.get_node("Player")
	actor.position = Vector2(260, 198)
	Input.action_press("pf_attack")
	for frame in 12: await physics_frame
	await _capture("run-and-gun")
	Input.action_release("pf_attack")
	world = load("res://examples/metroidvania/world.tres")
	await psx.stages.enter(world, &"atrium")
	actor = current_scene.get_node("Player")
	actor.position = Vector2(290, 198)
	for frame in 10: await physics_frame
	actor.combat.tick(0, {"attack": true})
	await _capture("metroidvania")
	var map_button := InputEventJoypadButton.new(); map_button.button_index = JOY_BUTTON_BACK; map_button.pressed = true
	Input.parse_input_event(map_button)
	for frame in 3: await process_frame
	if not current_scene.map_panel.visible: push_error("Select/Back did not open the map"); quit(1); return
	map_button = map_button.duplicate(); map_button.pressed = false; Input.parse_input_event(map_button)
	await _capture("metroidvania-map-first-room")
	psx.set_flag(world.flag(&"laboratory", "visited"), true)
	psx.set_flag(world.flag(&"archive", "visited"), true)
	await _capture("metroidvania-map-connected")
	map_button = map_button.duplicate(); map_button.pressed = true; Input.parse_input_event(map_button)
	for frame in 3: await process_frame
	if current_scene.map_panel.visible: push_error("Select/Back did not close the map"); quit(1); return
	map_button = map_button.duplicate(); map_button.pressed = false; Input.parse_input_event(map_button)
	var event := InputEventAction.new()
	event.action = &"pf_inventory"
	event.pressed = true
	for child in current_scene.get_children():
		if child.get_script() == load("res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd"): child._input(event)
	await _capture("metroidvania-inventory")
	quit()
func _capture(name: String) -> void:
	for frame in 3: await process_frame
	RenderingServer.force_draw(true)
	DirAccess.make_dir_recursive_absolute("res://tests/artifacts/side")
	print("Capture ", name, ": ", root.get_texture().get_image().save_png("res://tests/artifacts/side/" + name + ".png"))
