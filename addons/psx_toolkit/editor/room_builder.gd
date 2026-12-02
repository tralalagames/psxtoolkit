@tool
extends RefCounted

const PLAYER_2D = preload("res://addons/psx_toolkit/runtime/player_2d.gd")
const PLAYER_3D = preload("res://addons/psx_toolkit/runtime/player_3d.gd")
const TRIGGER = preload("res://addons/psx_toolkit/runtime/sequence_trigger.gd")
const SURFACE = preload("res://addons/psx_toolkit/shaders/retro_surface.gdshader")

static func build_2d(sequence: PSXSequence = null) -> Node2D:
	var room := Node2D.new()
	room.name = "AdventureRoom"
	_rect(room, "Floor", Rect2(-53, 0, 426, 240), Color("263d3b"))
	var tiles := Node2D.new()
	tiles.name = "FloorTiles"
	room.add_child(tiles)
	for x in range(-37, 357, 16):
		for y in range(32, 224, 16):
			_rect(tiles, "Tile_%d_%d" % [x, y], Rect2(x, y, 15, 15), Color("304943") if (x + y) % 32 == 0 else Color("2b433f"))
	_wall_2d(room, "NorthWall", Rect2(-53, 0, 426, 32))
	_wall_2d(room, "SouthWall", Rect2(-53, 224, 426, 16))
	_wall_2d(room, "WestWall", Rect2(-53, 0, 16, 240))
	_wall_2d(room, "EastWall", Rect2(357, 0, 16, 240))
	for x in [48, 240]:
		_wall_2d(room, "Bookshelf", Rect2(x, 48, 32, 24), Color("94794e"))
		for offset in [4, 10, 16, 23]:
			_rect(room, "Book", Rect2(x + offset, 51, 4, 14), Color("bc9870"))
	var player := CharacterBody2D.new()
	player.name = "Player"
	player.set_meta("psx_id", "hero")
	player.position = Vector2(160, 174)
	player.set_script(PLAYER_2D)
	player.add_to_group("psx_player", true)
	room.add_child(player)
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 5
	collision.shape = shape
	player.add_child(collision)
	_rect(player, "Shadow", Rect2(-7, -1, 14, 5), Color("182b32"))
	_rect(player, "Body", Rect2(-5, -12, 10, 14), Color("c0ac71"))
	_rect(player, "Head", Rect2(-4, -17, 8, 7), Color("e5c5a0"))
	_rect(player, "Hair", Rect2(-4, -18, 8, 3), Color("64493f"))
	_rect(player, "Scarf", Rect2(-5, -11, 10, 3), Color("aa545b"))
	var spawn := Marker2D.new()
	spawn.name = "Entry"
	spawn.position = player.position
	spawn.set_meta("psx_id", "entry")
	room.add_child(spawn)
	var camera := Camera2D.new()
	camera.name = "RoomCamera"
	camera.position = Vector2(160, 120)
	camera.set_meta("psx_id", "room_camera")
	room.add_child(camera)
	var area := Area2D.new()
	area.name = "ArchivePedestal"
	area.position = Vector2(160, 96)
	room.add_child(area)
	_rect(area, "Pedestal", Rect2(-12, -12, 24, 24), Color("b09861"))
	_rect(area, "Book", Rect2(-8, -8, 16, 10), Color("e7d7a3"))
	var trigger_shape := CollisionShape2D.new()
	var radius := CircleShape2D.new()
	radius.radius = 29
	trigger_shape.shape = radius
	area.add_child(trigger_shape)
	_trigger(area, sequence if sequence != null else _message("An unfinished story. Replace this sequence with your own."))
	_hud(room, "THE ARCHIVE / 2D", "WASD / arrows: move\nEnter / Space near the book: interact")
	return room

static func build_3d(sequence: PSXSequence = null) -> Node3D:
	var room := Node3D.new()
	room.name = "GalleryRoom"
	var world := WorldEnvironment.new()
	world.name = "Environment"
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("171c29")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("8792b0")
	world.environment.ambient_light_energy = 0.65
	room.add_child(world)
	var light := DirectionalLight3D.new()
	light.name = "Moonlight"
	light.rotation_degrees = Vector3(-55, -25, 0)
	light.light_color = Color("d3d0b7")
	light.light_energy = 1.0
	room.add_child(light)
	_box(room, "Floor", Vector3(0, -0.2, 0), Vector3(12, 0.4, 10), Color("545561"))
	var tiles := Node3D.new()
	tiles.name = "FloorTiles"
	room.add_child(tiles)
	for x in range(-5, 6, 2):
		for z in range(-4, 5, 2):
			_box(tiles, "Tile_%d_%d" % [x, z], Vector3(x, 0.006, z), Vector3(1.94, 0.01, 1.94), Color("636574") if (x + z) % 4 == 0 else Color("505463"), false)
	_box(room, "BackWall", Vector3(0, 1.6, -5), Vector3(12, 3.2, 0.3), Color("4b4657"))
	_box(room, "LeftWall", Vector3(-6, 1.6, 0), Vector3(0.3, 3.2, 10), Color("555267"))
	_box(room, "RightBoundary", Vector3(6, -0.05, 0), Vector3(0.3, 0.2, 10), Color("656171"))
	_box(room, "FrontBoundary", Vector3(0, -0.05, 5), Vector3(12, 0.2, 0.3), Color("656171"))
	for x in [-4, 4]:
		_box(room, "Column", Vector3(x, 1.5, -3.6), Vector3(0.7, 3, 0.7), Color("a49d93"))
	_box(room, "ArchiveDoor", Vector3(0, 1.1, -4.8), Vector3(1.6, 2.2, 0.2), Color("82614d"), false)
	_box(room, "Pedestal", Vector3(2.5, 0.5, 0), Vector3(1, 1, 1), Color("88828e"))
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_meta("psx_id", "hero")
	player.position = Vector3(0, 0.05, 2)
	player.set_script(PLAYER_3D)
	player.add_to_group("psx_player", true)
	room.add_child(player)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.24
	capsule.height = 1.35
	collider.shape = capsule
	collider.position.y = 0.68
	player.add_child(collider)
	_box(player, "Coat", Vector3(0, 0.65, 0), Vector3(0.48, 0.85, 0.32), Color("bca66d"), false)
	_box(player, "Head", Vector3(0, 1.22, 0), Vector3(0.32, 0.32, 0.3), Color("d6b392"), false)
	_box(player, "FacingMarker", Vector3(0, 1.2, -0.18), Vector3(0.24, 0.08, 0.04), Color("383745"), false)
	var spawn := Marker3D.new()
	spawn.name = "Entry"
	spawn.position = player.position
	spawn.set_meta("psx_id", "entry")
	room.add_child(spawn)
	var camera := Camera3D.new()
	camera.name = "WideCamera"
	camera.position = Vector3(9, 8, 12)
	camera.rotation = Basis.looking_at(Vector3(0, 0.5, 0) - camera.position).get_euler()
	camera.fov = 48
	camera.current = true
	camera.set_meta("psx_id", "wide_camera")
	room.add_child(camera)
	var close := Camera3D.new()
	close.name = "DetailCamera"
	close.position = Vector3(-1, 2.4, 2.6)
	close.rotation = Basis.looking_at(Vector3(2.5, 0.7, 0) - close.position).get_euler()
	close.set_meta("psx_id", "detail_camera")
	room.add_child(close)
	var animator := AnimationPlayer.new()
	animator.name = "RoomAnimation"
	animator.set_meta("psx_id", "room_animation")
	var reveal := Animation.new()
	reveal.length = 1.5
	var track := reveal.add_track(Animation.TYPE_VALUE)
	reveal.track_set_path(track, NodePath("DetailCamera:position"))
	reveal.track_insert_key(track, 0.0, close.position)
	reveal.track_insert_key(track, 1.5, close.position + Vector3(0.8, 0.3, 0))
	var library := AnimationLibrary.new()
	library.add_animation("reveal", reveal)
	animator.add_animation_library("", library)
	room.add_child(animator)
	var area := Area3D.new()
	area.name = "ReturnDoor"
	area.position = Vector3(0, 1, -3.7)
	room.add_child(area)
	var area_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.5, 2, 2)
	area_shape.shape = box
	area.add_child(area_shape)
	_trigger(area, sequence if sequence != null else _message("This door can connect to any room, in 2D or 3D."))
	_hud(room, "THE GALLERY / 3D", "W/S: forward/back | A/D: turn\nEnter / Space near the back door: interact")
	return room

static func save_room(root: Node, path: String) -> Error:
	_own_children(root, root)
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result == OK:
		result = ResourceSaver.save(packed, path)
	root.free()
	return result

static func _own_children(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		_own_children(child, root)

static func _rect(parent: Node, node_name: String, rect: Rect2, color: Color) -> void:
	var polygon := Polygon2D.new()
	polygon.name = node_name
	polygon.polygon = PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)])
	polygon.color = color
	parent.add_child(polygon, true)

static func _wall_2d(parent: Node, node_name: String, rect: Rect2, color: Color = Color("666a57")) -> void:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = rect.get_center()
	parent.add_child(body, true)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	_rect(body, "Visual", Rect2(-rect.size * 0.5, rect.size), color)

static func _box(parent: Node, node_name: String, pos: Vector3, size: Vector3, color: Color, solid: bool = true) -> void:
	var body: Node3D = StaticBody3D.new() if solid else Node3D.new()
	body.name = node_name
	body.position = pos
	parent.add_child(body, true)
	var visual := MeshInstance3D.new()
	visual.name = "Visual"
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("tint", color)
	visual.material_override = material
	body.add_child(visual)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)

static func _trigger(area: Node, sequence: PSXSequence) -> void:
	var trigger := Node.new()
	trigger.name = "SequenceTrigger"
	trigger.set_script(TRIGGER)
	trigger.set("sequence", sequence)
	area.add_child(trigger)

static func _message(message: String) -> PSXSequence:
	var sequence := PSXSequence.new()
	sequence.title = "Inspect"
	var step := PSXStep.new()
	step.kind = PSXStep.Kind.DIALOGUE
	step.text = message
	sequence.steps.append(step)
	return sequence

static func _hud(room: Node, title: String, controls: String) -> void:
	var layer := CanvasLayer.new()
	layer.name = "RoomTitle"
	room.add_child(layer)
	var label := Label.new()
	label.position = Vector2(9, 7)
	label.text = title
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("f0dca4"))
	layer.add_child(label)
	var help := Label.new()
	help.position = Vector2(9, 210)
	help.text = controls
	help.add_theme_font_size_override("font_size", 9)
	layer.add_child(help)
