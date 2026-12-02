extends SceneTree
func _initialize() -> void: run.call_deferred()
func frames(n: int) -> void:
	for i in n: await physics_frame
func capture(name: String) -> void:
	await frames(3); RenderingServer.force_draw(true); DirAccess.make_dir_recursive_absolute("res://tests/artifacts/genres-013"); root.get_texture().get_image().save_png("res://tests/artifacts/genres-013/"+name+".png")
func run() -> void:
	change_scene_to_file("res://examples/tactics/crossing.tscn"); await scene_changed; await frames(4); current_scene.begin(); current_scene.set_process(false); await capture("tactics")
	for dimension in ["2d","3d"]:
		change_scene_to_file("res://examples/rail_shooter_"+dimension+"/route.tscn"); await scene_changed; await frames(4); current_scene.begin(); current_scene.hud.panel.hide(); current_scene.set_process(false); current_scene.elapsed=5; current_scene.update_route()
		for i in 3: current_scene.spawn_target(current_scene.targets[i],i)
		current_scene.view.queue_redraw()
		await capture("rail-"+dimension)
		current_scene.profile.mode=1; current_scene.update_route(); current_scene.view.queue_redraw(); await capture("flight-"+dimension)
	change_scene_to_file("res://examples/rhythm/pulse.tscn"); await scene_changed; await frames(3); current_scene.begin(); current_scene.hud.panel.hide(); current_scene.set_process(false); current_scene.audio.stream_paused=true; current_scene.clock=1.7; current_scene.queue_redraw(); await capture("rhythm"); current_scene.queue_free(); await process_frame; await process_frame; quit()
