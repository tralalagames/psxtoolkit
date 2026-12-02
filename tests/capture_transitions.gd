extends SceneTree
var director: Node
var pending := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/artifacts/transitions")
	director = root.get_node("PSX")
	director.dialogue_changed.connect(func(text):
		if not text.is_empty(): director.set_deferred("_dialogue_accepted", true)
	)
	director.item_presentation_started.connect(_item)
	director.transitions.phase_changed.connect(_phase)
	var sequence: PSXSequence = load("res://examples/timeline/four_rooms.tres")
	if "--item-only" in OS.get_cmdline_user_args():
		sequence = sequence.duplicate(true)
		sequence.segments.assign([sequence.segments.back()])
	await director.play(sequence)
	while pending > 0: await process_frame
	quit()

func _phase(phase: StringName) -> void:
	var index: int = director.current_segment
	if index == 1 and phase == &"revealing":
		pending += 1
		await create_timer(0.5).timeout
		await _capture("dissolve")
		pending -= 1
	if index == 2 and phase == &"covering":
		pending += 1
		await create_timer(0.27).timeout
		await _capture("cracks")
		await create_timer(0.25).timeout
		await _capture("falling_shards")
		pending -= 1
	if index == 3 and phase == &"covering":
		pending += 1
		await create_timer(0.12).timeout
		await _capture("final_handoff")
		pending -= 1

func _item(_definition: PSXItem) -> void:
	pending += 1
	await _capture("item_acquired")
	await create_timer(0.3).timeout
	director.item_presentation.accept()
	pending -= 1

func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/artifacts/transitions/" + label + ".png")
	print("Captured ", label)
