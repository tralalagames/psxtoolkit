extends SceneTree
var hero: PSXAdventurePlayer
var director: Node
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/artifacts/adventure")
	director = root.get_node("PSX")
	change_scene_to_file("res://examples/timeline/workshop.tscn")
	await scene_changed
	await _capture("workshop")
	for button in current_scene.find_children("*", "Button", true, false):
		if button.text == "Play 2D action-adventure primer": button.pressed.emit()
	while current_scene == null or current_scene.scene_file_path != "res://examples/adventure/courtyard.tscn" or director.transitions.busy:
		await process_frame
	await physics_frame
	hero = current_scene.get_node("Player")
	await _capture("courtyard")
	var event := InputEventKey.new()
	event.keycode = KEY_TAB
	event.physical_keycode = KEY_TAB
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	await _capture("inventory")
	event = InputEventKey.new()
	event.keycode = KEY_TAB
	event.physical_keycode = KEY_TAB
	event.pressed = false
	Input.parse_input_event(event)
	event = InputEventKey.new()
	event.keycode = KEY_TAB
	event.physical_keycode = KEY_TAB
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	director.player_locked = false
	hero.set_physics_process(false)
	hero.position = Vector2(140, 150)
	hero.release_required = false
	hero.movement.jump()
	for frame in 15:
		await physics_frame
		hero.step(1.0 / 60, {"move": Vector2.RIGHT})
	await _capture("jump")
	await director.enter_adventure_room("res://examples/adventure/moonwell.tscn")
	await _capture("puzzle_room")
	director.set_flag(&"adventure_gate", true)
	await director.enter_adventure_room("res://examples/adventure/sanctuary.tscn")
	await create_timer(0.6).timeout
	await _capture("boss_telegraph")
	quit()
func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/artifacts/adventure/" + label + ".png")
	print("Captured ", label)
