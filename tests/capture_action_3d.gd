extends SceneTree
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	change_scene_to_file("res://examples/action_3d/plaza.tscn"); await scene_changed
	for frame in 10: await physics_frame
	var hero := current_scene.get_node("Player")
	for enemy in get_nodes_in_group("sh_enemy"): enemy.set_physics_process(false)
	hero.set_physics_process(false)
	await capture("plaza")
	hero.aiming = true; hero.cameras.track(0); await capture("focus")
	hero.aiming = false
	hero.position = Vector3(-5, 0.02, 7); hero.cameras.yaw = PI * 0.85; hero.cameras.track(0); await capture("platforms")
	var event := InputEventAction.new(); event.action = &"sh_inventory"; event.pressed = true
	current_scene.get_node("InventoryUI")._input(event); await capture("inventory"); current_scene.get_node("InventoryUI")._input(event)
	await root.get_node("PSX").enter_adventure_room("res://examples/action_3d/ruins.tscn")
	for enemy in get_nodes_in_group("sh_enemy"): enemy.set_physics_process(false)
	hero = current_scene.get_node("Player"); hero.set_physics_process(false); hero.position = Vector3(0, 0.02, 0); hero.cameras.snap()
	await capture("ruins")
	hero.combat.fire(); await capture("buster")
	change_scene_to_file("res://examples/timeline/workshop.tscn"); await scene_changed
	for child in current_scene.get_children():
		if child is ScrollContainer: child.set_deferred("scroll_vertical", 1000)
	await capture("workshop")
	quit()
func capture(title: String) -> void:
	for frame in 3: await process_frame
	RenderingServer.force_draw(true)
	DirAccess.make_dir_recursive_absolute("res://tests/artifacts/action_3d")
	print("Capture ", title, ": ", root.get_texture().get_image().save_png("res://tests/artifacts/action_3d/" + title + ".png"))
