extends SceneTree
var psx: Node
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX")
	psx.saves.storage_root = "user://psx-rail-captures/" + str(Time.get_ticks_usec())
	change_scene_to_file("res://examples/timeline/workshop.tscn")
	await scene_changed
	await _capture("workshop")
	var world := load("res://examples/platformer_3d/world.tres") as PSXStageWorld
	await psx.stages.enter(world, world.start)
	await _capture("world-map")
	var map_hero := current_scene.get_node("Player") as PSXRailPlayer
	for frame in 8: await physics_frame
	map_hero.inventory.grant(load("res://examples/platformer_3d/sky_relic.tres"))
	map_hero.health.current = 3
	print("Capture save fixture: ", psx.saves.save_slot(1, map_hero, "Chapter 1: Skygarden memories"))
	psx.saves.open_menu(map_hero, "Chapter 1: Skygarden memories")
	await _capture("save-slots")
	psx.saves.menu.close()
	await psx.stages.enter(world, &"windway")
	for frame in 15: await physics_frame
	await _capture("windway-start")
	var hero := current_scene.get_node("Player") as PSXRailPlayer
	hero.set_physics_process(false)
	hero.global_position = hero.rail.point(19) + Vector3.UP * 0.1
	hero.after_spawn()
	await _capture("windway-bend")
	psx.set_flag(world.flag(&"windway"), true)
	await psx.stages.enter(world, &"spiral")
	hero = current_scene.get_node("Player")
	hero.set_physics_process(false)
	hero.global_position = hero.rail.point(32) + Vector3.UP * 1.5
	hero.after_spawn()
	await _capture("spiral-jump")
	var event := InputEventAction.new()
	event.action = &"pf_inventory"
	event.pressed = true
	for child in current_scene.get_children():
		if child.get_script() == load("res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd"): child._input(event)
	await _capture("inventory")
	quit()
func _capture(name: String) -> void:
	for frame in 3: await process_frame
	RenderingServer.force_draw(true)
	DirAccess.make_dir_recursive_absolute("res://tests/artifacts/rail")
	print("Capture ", name, ": ", root.get_texture().get_image().save_png("res://tests/artifacts/rail/" + name + ".png"))
