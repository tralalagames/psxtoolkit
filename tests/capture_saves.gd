extends SceneTree
var director: Node
var saves: Node
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	director = root.get_node("PSX")
	saves = director.saves
	saves.storage_root = "user://psx-save-tests/capture-" + str(Time.get_ticks_usec())
	change_scene_to_file("res://examples/adventure/courtyard.tscn")
	await scene_changed
	await physics_frame
	var actor: PSXAdventurePlayer = current_scene.get_node("Player")
	actor.position = Vector2(40, 141)
	actor.facing = Vector2.UP
	actor.health.maximum = 12
	actor.health.current = 7
	actor.inventory.grant(load("res://examples/adventure/shrine_key.tres"), 1)
	actor.inventory.grant(load("res://examples/adventure/coins.tres"), 122)
	saves.play_seconds = 3723
	saves.save_slot(1, actor, "Chapter 1: Unlocked memories")
	actor.health.current = 12
	saves.play_seconds = 5580
	saves.save_slot(2, actor, "Chapter 1: Shrine restored")
	await _capture("save-point")
	current_scene.get_node("MemoryShrine").interact(actor)
	await _capture("save-slots")
	if saves.menu.close_button.size.y > 18: push_error("Close button exceeds header height")
	for bar in saves.menu.cards.find_children("*", "ProgressBar", true, false):
		if bar.size.y > 8: push_error("Health bar exceeds card height")
	saves.menu.choose_slot(1)
	await _capture("save-overwrite")
	saves.menu._cancel_confirm()
	saves.menu.close()
	change_scene_to_file("res://examples/timeline/workshop.tscn")
	await scene_changed
	await _capture("workshop-load")
	saves.open_menu(null, "", true)
	await _capture("load-slots")
	saves.menu.close()
	quit()
func _capture(title: String) -> void:
	for frame in 3: await process_frame
	RenderingServer.force_draw(true)
	var folder := "res://tests/artifacts/saves"
	DirAccess.make_dir_recursive_absolute(folder)
	var result := root.get_texture().get_image().save_png(folder + "/" + title + ".png")
	print("Capture ", title, ": ", error_string(result))
