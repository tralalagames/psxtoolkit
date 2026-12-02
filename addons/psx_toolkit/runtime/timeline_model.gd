@tool
extends RefCounted
## Pure pose evaluation is shared by runtime and isolated editor previews.

static func targets(root: Node) -> Dictionary:
	var result := {}
	_collect(root, result)
	return result

static func _collect(node: Node, result: Dictionary) -> void:
	var id := StringName(node.get_meta("psx_id", ""))
	if id != &"":
		# Null marks ambiguous IDs rather than silently picking the first one.
		result[id] = null if result.has(id) else node
	for child in node.get_children():
		_collect(child, result)

static func pose(node: Node) -> Dictionary:
	var result := {}
	if node is Node2D or node is Node3D:
		result["transform"] = node.transform
	if node is Camera2D:
		result["zoom"] = node.zoom
	if node is Camera3D:
		result["fov"] = node.fov
	return result

static func restore(node: Node, value: Dictionary) -> void:
	if not is_instance_valid(node):
		return
	for key in value:
		node.set(key, value[key])

static func capture(clip: PSXClip, node: Node, end: bool) -> Dictionary:
	var prefix := "to_" if end else "from_"
	var values := {"is_3d": node is Node3D}
	if node is Node3D:
		values[prefix + "3d"] = node.transform
	elif node is Node2D:
		values[prefix + "2d"] = node.transform
	if node is Camera2D:
		values[prefix + "zoom"] = node.zoom
	if node is Camera3D:
		values[prefix + "fov"] = node.fov
	return values

static func apply(clip: PSXClip, node: Node, time: float) -> void:
	if not is_instance_valid(node) or not clip.is_motion():
		return
	var amount := clip.weight(time)
	if clip.is_3d and node is Node3D:
		node.transform = clip.from_3d.interpolate_with(clip.to_3d, amount)
	elif not clip.is_3d and node is Node2D:
		node.transform = clip.from_2d.interpolate_with(clip.to_2d, amount)
	if node is Camera2D:
		node.zoom = clip.from_zoom.lerp(clip.to_zoom, amount)
		node.force_update_scroll()
	if node is Camera3D:
		node.fov = lerpf(clip.from_fov, clip.to_fov, amount)

static func activate_camera(node: Node) -> void:
	if node is Camera2D:
		node.enabled = true
		node.make_current()
		node.force_update_scroll()
	elif node is Camera3D:
		node.make_current()

static func validate(sequence: PSXSequence) -> PackedStringArray:
	var issues := PackedStringArray()
	for index in sequence.segments.size():
		var segment := sequence.segments[index]
		var prefix := "Room %d: " % (index + 1)
		if segment == null:
			issues.append(prefix + "empty segment")
			continue
		for profile in [segment.transition, segment.exit_transition]:
			if profile != null and (not is_finite(profile.duration) or profile.duration < 0 or profile.style < 0 or profile.style > PSXTransition.Style.SHATTER):
				issues.append(prefix + "invalid transition")
		var packed := load(segment.room_path) as PackedScene if ResourceLoader.exists(segment.room_path, "PackedScene") else null
		if packed == null:
			issues.append(prefix + "room scene missing: " + segment.room_path)
			continue
		var room := packed.instantiate()
		var bindings := targets(room)
		for id in bindings:
			if bindings[id] == null:
				issues.append(prefix + "duplicate target ID: " + str(id))
		if segment.spawn_id != &"":
			var spawn: Node = bindings.get(segment.spawn_id)
			if not (spawn is Node2D or spawn is Node3D):
				issues.append(prefix + "spawn not found: " + segment.spawn_id)
		if segment.gameplay_camera_id != &"":
			var camera: Node = bindings.get(segment.gameplay_camera_id)
			if not (camera is Camera2D or camera is Camera3D):
				issues.append(prefix + "gameplay camera not found: " + segment.gameplay_camera_id)
		for clip_index in segment.clips.size():
			var clip := segment.clips[clip_index]
			var at := prefix + "clip %d: " % (clip_index + 1)
			if clip == null:
				issues.append(at + "empty clip")
				continue
			if clip.start < 0 or clip.duration <= 0 or not is_finite(clip.start) or not is_finite(clip.duration):
				issues.append(at + "invalid timing")
			if clip.is_motion():
				var node: Node = bindings.get(clip.target_id)
				if node == null or (clip.is_3d and not node is Node3D) or (not clip.is_3d and not node is Node2D):
					issues.append(at + "motion target missing or dimension mismatch: " + clip.target_id)
				elif node is RigidBody2D or node is RigidBody3D:
					issues.append(at + "use a Node or CharacterBody for authored motion")
				elif clip.kind == PSXClip.Kind.CAMERA and not (node is Camera2D or node is Camera3D):
					issues.append(at + "camera clip needs a camera target")
				elif clip.kind == PSXClip.Kind.ACTOR and (node is Camera2D or node is Camera3D):
					issues.append(at + "use a Camera clip for camera targets")
				if clip.kind == PSXClip.Kind.CAMERA and (clip.from_zoom.x <= 0 or clip.from_zoom.y <= 0 or clip.to_zoom.x <= 0 or clip.to_zoom.y <= 0):
					issues.append(at + "camera zoom must be positive")
			if clip.kind == PSXClip.Kind.EVENT and clip.event_name == &"":
				issues.append(at + "event name is empty")
			if clip.kind == PSXClip.Kind.FLAG and clip.flag_name == &"":
				issues.append(at + "flag name is empty")
			if clip.kind == PSXClip.Kind.GIVE_ITEM:
				if clip.item == null or clip.item.id == &"" or clip.quantity <= 0:
					issues.append(at + "give-item needs an item ID and positive quantity")
				if clip.presentation_scene != null:
					var presentation := clip.presentation_scene.instantiate()
					if not presentation is PSXItemPresentation:
						issues.append(at + "presentation root must be PSXItemPresentation")
					presentation.free()
			for prior_index in clip_index:
				var prior := segment.clips[prior_index]
				if prior == null:
					continue
				var same_channel := (clip.is_motion() and prior.is_motion() and clip.target_id == prior.target_id) or (clip.kind == prior.kind and clip.kind in [PSXClip.Kind.CAMERA, PSXClip.Kind.DIALOGUE])
				if same_channel and clip.start < prior.end_time() - 0.0001 and prior.start < clip.end_time() - 0.0001:
					issues.append(at + "overlaps another clip on the same target/channel")
		room.free()
	return issues
