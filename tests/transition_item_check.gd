extends SceneTree
const MODEL = preload("res://addons/psx_toolkit/runtime/timeline_model.gd")
var failures := 0
var checks := 0
var director: Node
var handoffs := 0
var unsafe_handoffs := 0
var hold_probe := false
var probe_camera: Camera2D
var probe_pose := Transform2D.IDENTITY
var snap_seen := false
var award_count := 0
var finished := false
var result := false

func _initialize() -> void:
	_run.call_deferred()

func _process(_delta: float) -> bool:
	if hold_probe and is_instance_valid(probe_camera) and not director.transitions.covered:
		if probe_camera.transform != probe_pose: snap_seen = true
	return false

func _run() -> void:
	director = root.get_node("PSX")
	director.camera_handoff.connect(func():
		handoffs += 1
		if not director.transitions.covered: unsafe_handoffs += 1
		hold_probe = false
	)
	director.item_granted.connect(func(_item, _quantity): award_count += 1)
	director.sequence_finished.connect(func(_sequence, ok): finished = true; result = ok)
	change_scene_to_file("res://examples/timeline/archive.tscn")
	await scene_changed
	var sequence := _sequence()
	var segment := sequence.segments[0]
	var camera := PSXClip.new()
	camera.kind = PSXClip.Kind.CAMERA
	camera.target_id = &"room_camera"
	camera.duration = 0.12
	camera.from_2d.origin = Vector2(160, 120)
	camera.to_2d.origin = Vector2(180, 105)
	camera.to_zoom = Vector2(1.2, 1.2)
	segment.clips.append(camera)
	director.transitions.phase_changed.connect(func(phase):
		if phase == &"covering" and director.timeline_time >= 0.19 and is_instance_valid(probe_camera):
			probe_pose = probe_camera.transform
			hold_probe = true
	)
	for style in PSXTransition.Style.values():
		segment.exit_transition = PSXTransition.new()
		segment.exit_transition.style = style
		segment.exit_transition.duration = 0.15
		probe_camera = current_scene.get_node("RoomCamera")
		director.timeline_time = 0
		_check(await director.play(sequence), "Transition style %d completes" % style)
		_check(probe_camera.position == Vector2(160, 120) and probe_camera.zoom == Vector2.ONE, "Gameplay camera restored for style %d" % style)
	_check(handoffs == 3 and unsafe_handoffs == 0, "Every camera reset occurs behind the covered barrier")
	_check(not snap_seen, "Final camera pose stays fixed throughout cover animation")
	_check(not director.transitions.busy and not director.transitions.covered, "Transition overlay clears after playback")
	# Item during active dialogue/motion: both freeze and one acknowledgement is isolated.
	sequence = _sequence()
	segment = sequence.segments[0]
	segment.minimum_duration = 0.5
	var motion := PSXClip.new()
	motion.kind = PSXClip.Kind.ACTOR
	motion.target_id = &"hero"
	motion.from_2d.origin = Vector2(100, 150)
	motion.to_2d.origin = Vector2(150, 150)
	motion.duration = 0.5
	var speech := PSXClip.new()
	speech.kind = PSXClip.Kind.DIALOGUE
	speech.text = "The item must not acknowledge this dialogue."
	speech.duration = 0.3
	var award := PSXClip.new()
	award.kind = PSXClip.Kind.GIVE_ITEM
	award.start = 0.1
	award.presentation_scene = load("res://examples/timeline/key_presentation.tscn")
	award.item = PSXItem.new()
	award.item.id = &"test_key"
	award.item.display_name = "Test Key"
	award.quantity = 2
	award.grant_key = &"test_award"
	var flag := PSXClip.new()
	flag.kind = PSXClip.Kind.FLAG
	flag.flag_name = &"after_item"
	flag.start = 0.4
	segment.clips.assign([motion, speech, award, flag])
	finished = false
	director.play(sequence)
	await director.item_presentation_started
	_check(director.item_presentation.modulate.a > 0.99, "Custom intro retains its visible final pose during the item hold")
	var hero: Node2D = director.find_target(&"hero")
	var position := hero.position
	await create_timer(0.15).timeout
	_check(is_equal_approx(director.timeline_time, 0.1) and hero.position == position, "Item presentation freezes clock and actor")
	_check(director.item_count(&"test_key") == 2 and award_count == 1, "Item quantity granted exactly once")
	_check(not director._panel.visible and director.player_locked, "Item presentation owns input over dialogue")
	_accept()
	await director.item_presentation_finished
	_check(director._panel.visible and not director._dialogue_accepted, "Item acknowledgement restores unacknowledged parent dialogue")
	await create_timer(0.3).timeout
	_check(is_equal_approx(director.timeline_time, 0.3) and not director.get_flag(&"after_item"), "Parent dialogue still holds subsequent events")
	_accept()
	await director.sequence_finished
	_check(result and director.get_flag(&"after_item") and hero.position == Vector2(150, 150), "Parent timeline resumes through remaining motion and events")
	_check(await director.give_item(award.item, 2, award.grant_key), "Repeated award is a successful no-op")
	_check(director.item_count(&"test_key") == 2 and award_count == 1 and director.item_presentation == null, "Unique award ID prevents duplicate grant and presentation")
	# Cancellation retains the committed item but releases input and modal ownership.
	segment.clips.assign([motion, award])
	award.grant_key = &"cancel_award"
	finished = false
	director.play(sequence)
	await director.item_presentation_started
	director.cancel()
	await director.sequence_finished
	_check(not result and not director.player_locked and director.item_presentation == null, "Cancel closes item presentation and unlocks controls")
	_check(director.item_count(&"test_key") == 4 and director.granted_awards.has(&"cancel_award"), "Cancellation keeps committed grant and replay protection")
	_check(hero.process_mode == Node.PROCESS_MODE_INHERIT, "Cancellation restores actor processing")
	award.quantity = 0
	_check(not MODEL.validate(sequence).is_empty() and not await director.play(sequence), "Invalid item award rejected before playback")
	_check(director.item_count(&"test_key") == 4, "Invalid award does not mutate inventory")
	# Real room handoff: incoming camera initial pose is installed before reveal.
	sequence = _sequence()
	var second := sequence.segments[0].duplicate(true) as PSXSegment
	second.room_path = "res://examples/timeline/observatory.tscn"
	var incoming := camera.duplicate() as PSXClip
	incoming.from_2d.origin = Vector2(145, 105)
	second.clips.append(incoming)
	sequence.segments.append(second)
	var incoming_checked := [false]
	director.transitions.phase_changed.connect(func(phase):
		if phase == &"revealing" and director.current_segment == 1 and not incoming_checked[0]:
			incoming_checked[0] = true
			_check(director.find_target(&"room_camera").position == Vector2(145, 105), "Incoming first camera pose ready before reveal")
	)
	_check(await director.play(sequence) and incoming_checked[0], "Room transition continues sequence")
	_check(unsafe_handoffs == 0, "Cancellation and room changes also restore cameras under cover")
	print("Transition/item checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)

func _sequence() -> PSXSequence:
	var sequence := PSXSequence.new()
	var segment := PSXSegment.new()
	segment.room_path = "res://examples/timeline/archive.tscn"
	segment.gameplay_camera_id = &"room_camera"
	segment.minimum_duration = 0.2
	segment.fade_duration = 0
	sequence.segments.append(segment)
	return sequence

func _accept() -> void:
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	Input.parse_input_event(event)
	event = InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = false
	Input.parse_input_event(event)

func _check(value: bool, message: String) -> void:
	checks += 1
	if value: print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
