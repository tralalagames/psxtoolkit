extends SceneTree
const BUILDER = preload("res://addons/psx_toolkit/editor/room_builder.gd")

func _initialize() -> void:
	var visit := PSXSequence.new()
	visit.title = "Through the archive / cross-room cutscene"
	var intro := _step(PSXStep.Kind.DIALOGUE)
	intro.text = "The book describes a gallery beyond this room. Let's take a look."
	visit.steps.append(intro)
	var room := _step(PSXStep.Kind.CHANGE_ROOM)
	room.room_path = "res://examples/gallery_room.tscn"
	room.spawn_id = &"entry"
	room.duration = 0.5
	visit.steps.append(room)
	var camera := _step(PSXStep.Kind.CAMERA)
	camera.target_id = &"detail_camera"
	camera.duration = 0.0
	visit.steps.append(camera)
	var animation := _step(PSXStep.Kind.ANIMATION)
	animation.target_id = &"room_animation"
	animation.animation_name = &"reveal"
	visit.steps.append(animation)
	var reveal := _step(PSXStep.Kind.DIALOGUE)
	reveal.text = "A new room. The same cutscene. Camera motion comes from this room's editable animation."
	visit.steps.append(reveal)
	var wide := _step(PSXStep.Kind.CAMERA)
	wide.target_id = &"wide_camera"
	wide.duration = 0.2
	visit.steps.append(wide)
	var flag := _step(PSXStep.Kind.SET_FLAG)
	flag.flag_name = &"gallery_visited"
	visit.steps.append(flag)
	if ResourceSaver.save(visit, "res://examples/visit_gallery.tres") != OK:
		quit(1)
		return
	visit = load("res://examples/visit_gallery.tres")
	var back := PSXSequence.new()
	back.title = "Return to the archive"
	var return_room := _step(PSXStep.Kind.CHANGE_ROOM)
	return_room.room_path = "res://examples/adventure_room.tscn"
	return_room.spawn_id = &"entry"
	return_room.duration = 0.5
	back.steps.append(return_room)
	var message := _step(PSXStep.Kind.DIALOGUE)
	message.text = "Back in the archive. Story flags survive room changes; room geometry is rebuilt."
	back.steps.append(message)
	if ResourceSaver.save(back, "res://examples/return_to_archive.tres") != OK:
		quit(1)
		return
	back = load("res://examples/return_to_archive.tres")
	var first := BUILDER.save_room(BUILDER.build_2d(visit), "res://examples/adventure_room.tscn")
	var second := BUILDER.save_room(BUILDER.build_3d(back), "res://examples/gallery_room.tscn")
	print("Example scene generation: ", error_string(first), ", ", error_string(second))
	quit(0 if first == OK and second == OK else 1)

func _step(kind: PSXStep.Kind) -> PSXStep:
	var step := PSXStep.new()
	step.kind = kind
	return step
