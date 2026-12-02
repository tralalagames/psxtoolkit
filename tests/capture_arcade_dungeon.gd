extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	for row in [["shmup", "channel"], ["brawler", "docks"], ["dungeon", "vestibule"]]:
		change_scene_to_file("res://examples/%s/%s.tscn" % row); await scene_changed
		for i in 10: await physics_frame
		var hero: Node = current_scene.get_node("Player"); hero.health.vulnerable = false
		if row[0] == "shmup": current_scene.elapsed = 7
		if row[0] == "brawler": hero.position.x = 240
		for i in 80: await physics_frame
		RenderingServer.force_draw(true)
		DirAccess.make_dir_recursive_absolute("res://tests/artifacts/new-primers")
		root.get_texture().get_image().save_png("res://tests/artifacts/new-primers/" + row[0] + ".png")
	quit()
