extends SceneTree

func _initialize() -> void:
	_capture.call_deferred()

func _capture() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/artifacts")
	for room in ["adventure", "gallery"]:
		change_scene_to_file("res://examples/%s_room.tscn" % room)
		await scene_changed
		for frame in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_png("res://tests/artifacts/%s.png" % room)
		print("Captured ", room, ": ", error_string(result))
	quit()
