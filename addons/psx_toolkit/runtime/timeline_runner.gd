extends RefCounted
const MODEL = preload("res://addons/psx_toolkit/runtime/timeline_model.gd")
var director: Node

var bindings := {}
var modes := {}
var camera_poses := {}
var owned_segment: PSXSegment

func run(sequence: PSXSequence) -> bool:
	var errors := MODEL.validate(sequence)
	if not errors.is_empty():
		return director._fail("Timeline validation: " + "; ".join(errors))
	var succeeded := true
	for index in sequence.segments.size():
		if director._cancelled:
			succeeded = false
			break
		var segment := sequence.segments[index]
		director.current_segment = index
		var current: Node = director.get_tree().current_scene
		if index > 0 or current == null or current.scene_file_path != segment.room_path:
			if not await director.transition_room(segment.room_path, segment.spawn_id, _profile(segment), _release, _prepare.bind(segment)):
				succeeded = false
				break
		else:
			# Even an in-room start takes ownership behind a cover.
			var spawned := [false]
			var entered: bool = await director.transition_view(_profile(segment), func():
				spawned[0] = director._spawn(segment.spawn_id)
				if spawned[0]: _prepare(segment)
			)
			if not entered or not spawned[0]:
				succeeded = false
				break
		if director._cancelled:
			succeeded = false
			break
		director.segment_started.emit(index, segment)
		if not await _segment(segment):
			succeeded = false
			break
	if owned_segment != null:
		var exit_profile: PSXTransition = owned_segment.exit_transition
		if exit_profile == null:
			exit_profile = PSXTransition.new()
			exit_profile.duration = owned_segment.fade_duration
		await director.transition_view(exit_profile, _release)
	return succeeded and not director._cancelled

func _profile(segment: PSXSegment) -> PSXTransition:
	if segment.transition != null: return segment.transition
	var result := PSXTransition.new()
	result.duration = segment.fade_duration
	return result

func _prepare(segment: PSXSegment) -> void:
	owned_segment = segment
	bindings = MODEL.targets(director.get_tree().current_scene)
	for clip in segment.ordered_clips():
		if not clip.is_motion(): continue
		var node: Node = bindings.get(clip.target_id)
		if not is_instance_valid(node): continue
		if clip.kind == PSXClip.Kind.ACTOR and not modes.has(node):
			modes[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_DISABLED
		if clip.kind == PSXClip.Kind.CAMERA and not camera_poses.has(node):
			camera_poses[node] = MODEL.pose(node)
		if clip.start <= 0:
			MODEL.apply(clip, node, 0)
			if clip.kind == PSXClip.Kind.CAMERA: MODEL.activate_camera(node)

func _release() -> void:
	for node in modes:
		if is_instance_valid(node): node.process_mode = modes[node]
	for node in camera_poses:
		if is_instance_valid(node): MODEL.restore(node, camera_poses[node])
	if owned_segment != null:
		if owned_segment.gameplay_camera_id != &"":
			MODEL.activate_camera(bindings.get(owned_segment.gameplay_camera_id))
		director.camera_handoff.emit()
	modes.clear()
	camera_poses.clear()
	bindings.clear()
	owned_segment = null

func _segment(segment: PSXSegment) -> bool:
	var clips := segment.ordered_clips()
	for clip in clips:
		if clip.is_motion() and not is_instance_valid(bindings.get(clip.target_id)):
			return director._fail("Runtime target missing: " + clip.target_id)
	var time := 0.0
	var fired := {}
	var active_dialogue: PSXClip
	var succeeded := true
	while true:
		if director._cancelled:
			succeeded = false
			break
		# Pose evaluation precedes holds so all tracks stop at the same exact time.
		for clip in clips:
			if clip.is_motion() and clip.start <= time + 0.00001:
				var node: Node = bindings.get(clip.target_id)
				if not is_instance_valid(node):
					succeeded = director._fail("A controlled target was removed during playback.")
					break
				MODEL.apply(clip, node, time)
		if not succeeded:
			break
		director.timeline_time = time
		director.timeline_tick.emit(director.current_segment, time)
		if active_dialogue != null and time >= active_dialogue.end_time() - 0.00001:
			while active_dialogue.wait_for_input and not director._dialogue_accepted and not director._cancelled:
				await director.get_tree().process_frame
			director._panel.hide()
			director.dialogue_changed.emit("")
			active_dialogue = null
			if director._cancelled:
				succeeded = false
				break
		for clip in clips:
			if clip.start > time + 0.00001 or fired.has(clip):
				continue
			if director._cancelled: break
			fired[clip] = true
			director.clip_started.emit(clip)
			match clip.kind:
				PSXClip.Kind.CAMERA:
					MODEL.activate_camera(bindings.get(clip.target_id))
				PSXClip.Kind.DIALOGUE:
					active_dialogue = clip
					director._dialogue_accepted = false
					director._text.text = clip.text + ("\n\n[Enter / Space] Continue" if clip.wait_for_input else "")
					director._panel.show()
					director.dialogue_changed.emit(clip.text)
				PSXClip.Kind.EVENT:
					director.event_requested.emit(clip.event_name, clip.payload.duplicate(true))
				PSXClip.Kind.GIVE_ITEM:
					if not await director.give_item(clip.item, clip.quantity, clip.grant_key, clip.presentation_scene):
						succeeded = false
						break
				PSXClip.Kind.FLAG:
					director.set_flag(clip.flag_name, clip.flag_value)
		if director._cancelled or not succeeded:
			succeeded = false
			break
		if time >= segment.length() - 0.00001:
			break
		await director.get_tree().process_frame
		var next_time := minf(time + director.get_process_delta_time(), segment.length())
		# Never skip a clip boundary, even on a slow frame.
		for clip in clips:
			for boundary in [clip.start, clip.end_time()]:
				if boundary > time + 0.00001:
					next_time = minf(next_time, boundary)
		time = next_time
	return succeeded
