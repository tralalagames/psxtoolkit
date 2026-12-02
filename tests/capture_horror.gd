extends SceneTree
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	change_scene_to_file("res://examples/survival_horror/entrance.tscn")
	await scene_changed
	for frame in 8: await physics_frame
	var actor := current_scene.get_node("Player")
	actor.set_physics_process(false)
	for enemy in get_nodes_in_group("sh_enemy"): enemy.set_physics_process(false)
	await capture("exploration")
	actor.set_aiming(true); await capture("fixed-aim")
	actor.switch_view(); await capture("shoulder-aim")
	actor.set_aiming(false)
	var event := InputEventAction.new(); event.action = &"sh_inventory"; event.pressed = true
	current_scene.get_node("InventoryUI")._input(event); await capture("inventory"); current_scene.get_node("InventoryUI")._input(event)
	current_scene.get_node("HUD").open_storage(); await capture("storage"); current_scene.get_node("HUD").close_storage()
	var psx := root.get_node("PSX"); psx.saves.storage_root = "user://horror-captures/" + str(Time.get_ticks_usec())
	psx.saves.save_slot(1, actor, "Chapter 1: The silent ward")
	psx.saves.open_menu(actor, "Chapter 1: The silent ward"); await capture("save"); psx.saves.menu.close()
	await psx.enter_adventure_room("res://examples/survival_horror/ward.tscn")
	await capture("ward")
	quit()
func capture(title: String) -> void:
	for frame in 3: await process_frame
	RenderingServer.force_draw(true)
	DirAccess.make_dir_recursive_absolute("res://tests/artifacts/horror")
	print("Capture ", title, ": ", root.get_texture().get_image().save_png("res://tests/artifacts/horror/" + title + ".png"))
