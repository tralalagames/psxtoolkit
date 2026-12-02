extends SceneTree
var failures: int = 0
var dialogue_count: int = 0
var event_seen: bool = false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var director := root.get_node("PSX")
	director.dialogue_changed.connect(_dialogue)
	_check(change_scene_to_file("res://examples/adventure_room.tscn") == OK, "Load 2D room")
	await scene_changed
	await physics_frame
	var player := get_first_node_in_group("psx_player") as CharacterBody2D
	_check(player != null, "2D player is registered")
	var initial_position := player.position
	Input.action_press("ui_right")
	for tick in 8:
		await physics_frame
	Input.action_release("ui_right")
	_check(player.position.x > initial_position.x, "2D controller moves")
	# Lock during a wait; reject concurrent playback without disturbing that lock.
	var wait_sequence := PSXSequence.new()
	var wait_step := _step(PSXStep.Kind.WAIT)
	wait_step.duration = 0.2
	wait_sequence.steps.append(wait_step)
	director.play(wait_sequence)
	_check(director.player_locked, "Sequence locks player")
	_check(not await director.play(wait_sequence), "Concurrent sequence rejected")
	var locked_position := player.position
	Input.action_press("ui_right")
	await create_timer(0.08).timeout
	Input.action_release("ui_right")
	_check(player.position == locked_position, "Player cannot move during a locked sequence")
	await director.sequence_finished
	var success: bool = await director.play(load("res://examples/visit_gallery.tres"))
	_check(success, "Cross-room sequence succeeds")
	_check(current_scene.name == "GalleryRoom", "Sequence loads 3D room")
	_check(director.get_flag(&"gallery_visited"), "Sequence continues after room unload")
	_check(dialogue_count == 2, "Dialogue continues across room load")
	_check(not director.player_locked and not director.running, "Player control restored")
	_check(root.get_viewport().get_camera_3d().get_meta("psx_id") == "wide_camera", "Camera target restored after reveal")
	var detail: Camera3D = director.find_target(&"detail_camera")
	_check(detail.position.distance_to(Vector3(-0.2, 2.7, 2.6)) < 0.01, "Room-local camera animation completes")
	var player3 := get_first_node_in_group("psx_player") as CharacterBody3D
	_check(player3 != null, "3D player replaces 2D player")
	var start3 := player3.position
	Input.action_press("ui_up")
	for tick in 8:
		await physics_frame
	Input.action_release("ui_up")
	_check(player3.position.z < start3.z, "3D tank controller moves forward")
	_check(await director.play(load("res://examples/return_to_archive.tres")), "Return sequence succeeds")
	_check(director.get_flag(&"gallery_visited"), "Story flag survives return")
	_check(current_scene.name == "AdventureRoom", "Return loads 2D room")
	var events := PSXSequence.new()
	events.lock_player = false
	var event := _step(PSXStep.Kind.EVENT)
	event.event_name = &"boss_start"
	event.payload = {"arena": "courtyard"}
	events.steps.append(event)
	director.event_requested.connect(func(key: StringName, payload: Dictionary):
		event_seen = key == &"boss_start" and payload.get("arena") == "courtyard"
		director.set_flag(&"boss_defeated", true)
	)
	var gate := _step(PSXStep.Kind.WAIT_FOR_FLAG)
	gate.flag_name = &"boss_defeated"
	events.steps.append(gate)
	_check(await director.play(events) and event_seen, "Custom event and flag gate contract")
	var invalid := PSXSequence.new()
	var missing := _step(PSXStep.Kind.CAMERA)
	missing.target_id = &"missing"
	invalid.steps.append(missing)
	_check(not await director.play(invalid), "Missing target fails safely")
	_check(not director.player_locked and not director.last_error.is_empty(), "Failure unlocks player and explains error")
	var timeout_sequence := PSXSequence.new()
	var timeout_step := _step(PSXStep.Kind.WAIT_FOR_FLAG)
	timeout_step.flag_name = &"never_set"
	timeout_step.timeout = 0.03
	timeout_sequence.steps.append(timeout_step)
	_check(not await director.play(timeout_sequence), "Unresolved flag times out")
	director.call_deferred("cancel")
	_check(not await director.play(wait_sequence), "Cancellation stops pending step")
	_check(not director.player_locked, "Cancellation restores controls")
	print("PSX Toolkit integration checks: ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(0 if failures == 0 else 1)

func _dialogue(message: String) -> void:
	if not message.is_empty():
		dialogue_count += 1
		_accept.call_deferred()

func _accept() -> void:
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	Input.parse_input_event(event)
	event = InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = false
	Input.parse_input_event(event)

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + label)
	else:
		print("PASS: ", label)

func _step(kind: PSXStep.Kind) -> PSXStep:
	var step := PSXStep.new()
	step.kind = kind
	return step
