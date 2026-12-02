extends SceneTree
const MODEL = preload("res://addons/psx_toolkit/runtime/timeline_model.gd")
const PREVIEW = preload("res://addons/psx_toolkit/editor/timeline_preview.gd")
var failures := 0
var rooms: Array[String] = []
var events: Array[StringName] = []
var dialogues := 0
var auto_accept := true
var director: Node

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	director = root.get_node("PSX")
	director.segment_started.connect(func(_i, segment): rooms.append(segment.title))
	director.event_requested.connect(func(key, _payload): events.append(key))
	director.item_presentation_started.connect(func(_item): director.item_presentation.accept())
	director.dialogue_changed.connect(func(text):
		if not text.is_empty():
			dialogues += 1
			if auto_accept: _accept.call_deferred()
	)
	var sequence: PSXSequence = load("res://examples/timeline/four_rooms.tres")
	_check(MODEL.validate(sequence).is_empty(), "Four-room targets and parallel tracks validate")
	Engine.time_scale = 10
	_check(await director.play(sequence), "Full timeline plays across all four rooms")
	_check(rooms == ["Archive / 2D", "Observatory / 2D", "Gallery / 3D", "Vault / 3D"], "Room order is 2D, 2D, 3D, 3D")
	_check(events == [&"archive_open", &"starmap_on", &"gallery_open", &"relic_reveal"], "Each event fires once across transitions")
	_check(dialogues == 6, "All dialogue survives scene transitions")
	_check(director.get_flag(&"archive_opened") and director.get_flag(&"starmap_read") and director.get_flag(&"astral_key_found"), "Flags persist across four rooms")
	_check(current_scene.get_node("Relic").visible, "Inspector-configured event receiver reveals the relic")
	var hero: Node3D = director.find_target(&"hero")
	_check(hero.position.distance_to(Vector3(0.8, 0.05, 0.4)) < 0.05, "3D character reaches captured endpoint")
	_check(hero.process_mode == Node.PROCESS_MODE_INHERIT and not director.player_locked, "Actor processing and input restored")
	var camera: Camera3D = director.find_target(&"wide_camera")
	_check(camera.position.distance_to(Vector3(9, 8, 12)) < 0.01 and is_equal_approx(camera.fov, 48), "Gameplay camera pose and FOV restored")
	# Exercise standalone pair playback, including its 2D endpoint and event effect.
	_check(await director.play(load("res://examples/timeline/two_rooms_2d.tres")), "2D pair runs independently")
	var hero2: Node2D = director.find_target(&"hero")
	_check(hero2.position.distance_to(Vector2(135, 131)) < 0.1, "2D character reaches captured endpoint")
	_check(current_scene.get_node("StarMap").visible, "2D event response executes")
	# A dialogue hold must stop every track at its endpoint, not just the dialogue.
	Engine.time_scale = 1
	auto_accept = false
	var hold_sequence := PSXSequence.new()
	var hold_segment := sequence.segments[1].duplicate(true) as PSXSegment
	hold_segment.clips.clear()
	hold_segment.minimum_duration = 0.5
	hold_segment.fade_duration = 0
	hold_segment.transition = null
	var movement := PSXClip.new()
	movement.kind = PSXClip.Kind.ACTOR
	movement.target_id = &"hero"
	movement.from_2d.origin = Vector2(90, 172)
	movement.to_2d.origin = Vector2(140, 130)
	movement.duration = 0.5
	movement.easing = PSXClip.Easing.LINEAR
	var speech := PSXClip.new()
	speech.kind = PSXClip.Kind.DIALOGUE
	speech.start = 0
	speech.duration = 0.1
	speech.text = "Hold test"
	hold_segment.clips.assign([movement, speech])
	hold_sequence.segments.append(hold_segment)
	director.play(hold_sequence)
	await create_timer(0.2).timeout
	var held: Vector2 = hero2.position
	_check(absf(director.timeline_time - 0.1) < 0.001, "Dialogue holds the clock at its exact endpoint")
	await create_timer(0.12).timeout
	_check(hero2.position == held and director.player_locked, "Character holds while dialogue waits for input")
	_accept()
	await director.sequence_finished
	_check(hero2.position.distance_to(Vector2(140, 130)) < 0.1, "All tracks continue after dialogue acknowledgement")
	auto_accept = true
	# Pure preview sampling must restore time-zero state and never dispatch events.
	var preview := PREVIEW.new()
	root.add_child(preview)
	var event_count := events.size()
	var saved_flags: Dictionary = director.flags.duplicate()
	preview.load_segment(sequence.segments[3])
	preview.seek(4.8)
	var preview_hero: Node3D = preview.bindings[&"hero"]
	_check(preview_hero.position.distance_to(Vector3(0.8, 0.05, 0.4)) < 0.01, "Scrub preview matches runtime endpoint")
	preview.seek(0)
	_check(preview_hero.position.distance_to(Vector3(0, 0.05, 2)) < 0.01, "Backward scrub restores initial pose")
	_check(events.size() == event_count and director.flags == saved_flags, "Scrubbing does not execute events or change flags")
	_check(not preview._room.get_node("Relic").visible, "Preview does not execute room event receivers")
	_check(hero2.position.distance_to(Vector2(140, 130)) < 0.1, "Preview does not alter the live room")
	preview.free()
	# Resource save/reload preserves full poses and clip metadata.
	DirAccess.make_dir_recursive_absolute("res://.godot/timeline-tests")
	var file := "res://.godot/timeline-tests/roundtrip.tres"
	_check(ResourceSaver.save(sequence, file) == OK, "Timeline resource saves")
	var restored := ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_IGNORE) as PSXSequence
	_check(restored.segments.size() == 4 and restored.segments[3].clips[2].to_3d == sequence.segments[3].clips[2].to_3d, "Timeline poses survive serialization")
	var bad := sequence.duplicate(true) as PSXSequence
	bad.segments[0].clips.append(bad.segments[0].clips[0].duplicate(true))
	_check(not MODEL.validate(bad).is_empty(), "Overlapping motions on one actor are rejected")
	_check(not await director.play(bad) and not director.player_locked, "Invalid timeline fails before playback and releases input")
	bad = sequence.duplicate(true)
	bad.segments[0].clips[0].target_id = &"missing_actor"
	_check(not MODEL.validate(bad).is_empty(), "Broken target IDs are reported")
	bad.segments[0].room_path = "res://missing_room.tscn"
	_check(not MODEL.validate(bad).is_empty(), "Missing rooms are reported")
	# Cancellation restores actors and camera even mid-motion.
	hold_segment.clips.erase(speech)
	director.play(hold_sequence)
	await process_frame
	director.cancel()
	await director.sequence_finished
	_check(not director.running and not director.player_locked and hero2.process_mode == Node.PROCESS_MODE_INHERIT, "Cancellation restores actor ownership and controls")
	print("Timeline checks: ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(0 if failures == 0 else 1)

func _accept() -> void:
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	Input.parse_input_event(event)
	event = InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = false
	Input.parse_input_event(event)

func _check(value: bool, description: String) -> void:
	if value:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)
