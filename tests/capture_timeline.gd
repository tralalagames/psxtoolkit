extends SceneTree
var director: Node
var captured: Dictionary = {}
var pending: bool = false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/artifacts/timeline")
	director = root.get_node("PSX")
	director.item_presentation_started.connect(func(_item): director.item_presentation.accept())
	director.dialogue_changed.connect(func(text):
		if not text.is_empty():
			director.set_deferred("_dialogue_accepted", true)
	)
	director.timeline_tick.connect(_tick)
	await director.play(load("res://examples/timeline/four_rooms.tres"))
	while pending:
		await process_frame
	quit()

func _tick(index: int, time: float) -> void:
	if time < 3.8 or captured.has(index): return
	captured[index] = true
	pending = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/artifacts/timeline/room_%d.png" % (index + 1))
	print("Captured timeline room ", index + 1)
	pending = false
