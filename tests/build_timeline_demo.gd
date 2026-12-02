extends SceneTree
const BUILDER = preload("res://addons/psx_toolkit/editor/room_builder.gd")
const MODEL = preload("res://addons/psx_toolkit/runtime/timeline_model.gd")
const RECEIVER = preload("res://addons/psx_toolkit/runtime/event_receiver.gd")
const FOLDER = "res://examples/timeline/"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var sequence := PSXSequence.new()
	sequence.title = "The Astral Key / four-room cutscene"
	var paths := ["archive", "observatory", "gallery", "vault"]
	var rooms: Array[Node] = []
	for index in 4:
		var room: Node = BUILDER.build_2d() if index < 2 else BUILDER.build_3d()
		room.name = paths[index].capitalize()
		room.get_node("RoomTitle").get_child(0).text = "%02d / %s / %s" % [index + 1, paths[index].to_upper(), "2D" if index < 2 else "3D"]
		room.get_node("RoomTitle").get_child(1).text = ""
		var hero := room.get_node("Player")
		hero.set_meta("psx_id", "hero")
		var guide := hero.duplicate()
		guide.name = "Guide"
		guide.set_script(null)
		guide.remove_from_group("psx_player")
		guide.set_meta("psx_id", "guide")
		if index < 2:
			guide.position = Vector2(220, 130)
			guide.get_node("Body").color = Color("83bcb1")
		else:
			guide.position = Vector3(-2, 0.05, -0.5)
			var coat: ShaderMaterial = guide.get_node("Coat/Visual").material_override.duplicate()
			coat.set_shader_parameter("tint", Color("699caa"))
			guide.get_node("Coat/Visual").material_override = coat
		room.add_child(guide)
		var segment := PSXSegment.new()
		segment.title = "%s / %s" % [paths[index].capitalize(), "2D" if index < 2 else "3D"]
		segment.room_path = FOLDER + paths[index] + ".tscn"
		segment.gameplay_camera_id = &"room_camera" if index < 2 else &"wide_camera"
		segment.minimum_duration = 5.0
		segment.fade_duration = 0.5
		segment.transition = PSXTransition.new()
		segment.transition.style = [PSXTransition.Style.FADE, PSXTransition.Style.DISSOLVE, PSXTransition.Style.SHATTER, PSXTransition.Style.DISSOLVE][index]
		segment.transition.duration = 1.2
		if index == 0:
			_build_archive(room, segment)
		elif index == 1:
			_build_observatory(room, segment)
		elif index == 2:
			_build_gallery(room, segment)
		else:
			_build_vault(room, segment)
		sequence.segments.append(segment)
		rooms.append(room)
	var three_d := PSXSequence.new()
	three_d.title = "The Astral Key / 3D pair"
	three_d.segments.assign(sequence.segments.slice(2))
	var two_d := PSXSequence.new()
	two_d.title = "The Astral Key / 2D pair"
	two_d.segments.assign(sequence.segments.slice(0, 2))
	var error := ResourceSaver.save(sequence, FOLDER + "four_rooms.tres")
	error |= ResourceSaver.save(two_d, FOLDER + "two_rooms_2d.tres")
	error |= ResourceSaver.save(three_d, FOLDER + "two_rooms_3d.tres")
	for index in rooms.size():
		# Allow replay by interacting with the starting book/door after playback.
		var trigger_path := "ArchivePedestal/SequenceTrigger" if index < 2 else "ReturnDoor/SequenceTrigger"
		rooms[index].get_node(trigger_path).sequence = load(FOLDER + ("two_rooms_2d.tres" if index < 2 else "two_rooms_3d.tres"))
		error |= BUILDER.save_room(rooms[index], sequence.segments[index].room_path)
	var issues := MODEL.validate(sequence)
	for issue in issues:
		push_error(issue)
	print("Four-room demo generation: ", "OK" if error == OK and issues.is_empty() else "FAILED")
	quit(0 if error == OK and issues.is_empty() else 1)

func _motion(segment: PSXSegment, node: Node, id: StringName, end: Variant, duration: float = 3.0) -> PSXClip:
	var clip := PSXClip.new()
	clip.kind = PSXClip.Kind.CAMERA if node is Camera2D or node is Camera3D else PSXClip.Kind.ACTOR
	clip.target_id = id
	clip.duration = duration
	for key in MODEL.capture(clip, node, false): clip.set(key, MODEL.capture(clip, node, false)[key])
	for key in MODEL.capture(clip, node, true): clip.set(key, MODEL.capture(clip, node, true)[key])
	if node is Node2D:
		clip.to_2d.origin = end
	else:
		clip.to_3d.origin = end
	segment.clips.append(clip)
	return clip

func _dialogue(segment: PSXSegment, text: String, start: float, duration: float) -> void:
	var clip := PSXClip.new()
	clip.kind = PSXClip.Kind.DIALOGUE
	clip.start = start
	clip.duration = duration
	clip.text = text
	segment.clips.append(clip)

func _event(segment: PSXSegment, event_name: StringName, start: float) -> void:
	var clip := PSXClip.new()
	clip.kind = PSXClip.Kind.EVENT
	clip.event_name = event_name
	clip.start = start
	segment.clips.append(clip)

func _flag(segment: PSXSegment, name: StringName, start: float) -> void:
	var clip := PSXClip.new()
	clip.kind = PSXClip.Kind.FLAG
	clip.flag_name = name
	clip.start = start
	segment.clips.append(clip)

func _receiver(room: Node, event: StringName, target: String, response: int) -> Node:
	var receiver := Node.new()
	receiver.name = "On_" + str(event)
	receiver.set_script(RECEIVER)
	receiver.event_name = event
	receiver.target = NodePath("../" + target)
	receiver.response = response
	room.add_child(receiver)
	return receiver

func _animate(room: Node, node: Node, end: Variant, event: StringName) -> void:
	var animator := AnimationPlayer.new()
	animator.name = "EventAnimation"
	room.add_child(animator)
	var clip := Animation.new()
	clip.length = 0.65
	var track := clip.add_track(Animation.TYPE_VALUE)
	clip.track_set_path(track, NodePath(str(room.get_path_to(node)) + ":position"))
	clip.track_insert_key(track, 0, node.position)
	clip.track_insert_key(track, 0.65, end)
	var library := AnimationLibrary.new()
	library.add_animation("open", clip)
	animator.add_animation_library("", library)
	var receiver := _receiver(room, event, "EventAnimation", 1)
	receiver.animation_name = &"open"

func _build_archive(room: Node, segment: PSXSegment) -> void:
	_motion(segment, room.get_node("Player"), &"hero", Vector2(155, 121), 2.5)
	_motion(segment, room.get_node("Guide"), &"guide", Vector2(194, 114), 3)
	var camera := _motion(segment, room.get_node("RoomCamera"), &"room_camera", Vector2(160, 109), 3)
	camera.to_zoom = Vector2(1.1, 1.1)
	_dialogue(segment, "GUIDE: The atlas points to the old observatory. Watch the northern door.", 0.7, 2.0)
	BUILDER._rect(room, "SealedDoor", Rect2(-15, -4, 30, 8), Color("b38b58"))
	room.get_node("SealedDoor").position = Vector2(160, 34)
	_animate(room, room.get_node("SealedDoor"), Vector2(195, 34), &"archive_open")
	_event(segment, &"archive_open", 2.9)
	_dialogue(segment, "The seal yields. We can continue the same cutscene in the next room.", 3.5, 1.3)
	_flag(segment, &"archive_opened", 4.9)

func _build_observatory(room: Node, segment: PSXSegment) -> void:
	room.get_node("Floor").color = Color("272b4a")
	for tile in room.get_node("FloorTiles").get_children():
		tile.color = Color("38405c") if tile.get_index() % 2 == 0 else Color("30364f")
	room.get_node("Player").position = Vector2(90, 172)
	room.get_node("Entry").position = Vector2(90, 172)
	BUILDER._rect(room, "StarMap", Rect2(185, 80, 32, 5), Color("a6ccdc"))
	room.get_node("StarMap").visible = false
	_receiver(room, &"starmap_on", "StarMap", 2)
	_motion(segment, room.get_node("Player"), &"hero", Vector2(135, 131), 2.8)
	_motion(segment, room.get_node("Guide"), &"guide", Vector2(203, 111), 2.5)
	var camera := _motion(segment, room.get_node("RoomCamera"), &"room_camera", Vector2(174, 119), 3)
	camera.to_zoom = Vector2(1.08, 1.08)
	_event(segment, &"starmap_on", 1.8)
	_dialogue(segment, "GUIDE: There. The star map names a gallery, and a vault beyond it.", 2.0, 2.4)
	_flag(segment, &"starmap_read", 4.5)

func _build_gallery(room: Node, segment: PSXSegment) -> void:
	_motion(segment, room.get_node("Player"), &"hero", Vector3(0, 0.05, -0.8), 3)
	_motion(segment, room.get_node("Guide"), &"guide", Vector3(-1.2, 0.05, -1), 2.8)
	var camera := _motion(segment, room.get_node("WideCamera"), &"wide_camera", Vector3(7.5, 5.5, 10), 3.5)
	camera.to_3d.basis = Basis.looking_at(Vector3(0, 0.8, -0.5) - camera.to_3d.origin)
	camera.to_fov = 45
	_dialogue(segment, "GUIDE: New dimensions, same timeline. The gallery door is responding to the key.", 0.8, 1.7)
	_animate(room, room.get_node("ArchiveDoor"), Vector3(-1.8, 1.1, -4.8), &"gallery_open")
	_event(segment, &"gallery_open", 2.7)
	_flag(segment, &"gallery_unsealed", 4.4)

func _build_vault(room: Node, segment: PSXSegment) -> void:
	room.get_node("Moonlight").light_color = Color("e7b885")
	room.get_node("Environment").environment = room.get_node("Environment").environment.duplicate()
	room.get_node("Environment").environment.ambient_light_color = Color("997e9d")
	BUILDER._box(room, "Dais", Vector3(1.8, 0.18, -1), Vector3(2, 0.35, 2), Color("826b82"))
	BUILDER._box(room, "Relic", Vector3(1.8, 1.4, -1), Vector3(0.45, 0.7, 0.45), Color("f2cd7c"), false)
	room.get_node("Relic").rotation_degrees = Vector3(0, 35, 20)
	room.get_node("Relic").visible = false
	_receiver(room, &"relic_reveal", "Relic", 2)
	_motion(segment, room.get_node("Player"), &"hero", Vector3(0.8, 0.05, 0.4), 2.8)
	_motion(segment, room.get_node("Guide"), &"guide", Vector3(-0.8, 0.05, -0.5), 3)
	var camera := _motion(segment, room.get_node("WideCamera"), &"wide_camera", Vector3(5, 3.8, 7), 3.5)
	camera.to_3d.basis = Basis.looking_at(Vector3(1, 0.9, -0.5) - camera.to_3d.origin)
	camera.to_fov = 43
	_event(segment, &"relic_reveal", 2)
	_dialogue(segment, "GUIDE: The Astral Key is yours. Take it; the next door awaits.", 2.2, 2.3)
	var item := PSXItem.new()
	item.id = &"astral_key"
	item.display_name = "Astral Key"
	item.description = "A star-forged key to the sealed passage."
	item.icon = load("res://examples/timeline/astral_key.svg")
	ResourceSaver.save(item, FOLDER + "astral_key.tres")
	var award := PSXClip.new()
	award.kind = PSXClip.Kind.GIVE_ITEM
	award.item = item
	award.presentation_scene = load(FOLDER + "key_presentation.tscn")
	award.start = 4.6
	award.grant_key = &"vault_astral_key"
	segment.clips.append(award)
	_flag(segment, &"astral_key_found", 4.7)
	_dialogue(segment, "GUIDE: Keep it safe. Now, let us open that passage.", 4.8, 1.5)
	segment.minimum_duration = 6.5
