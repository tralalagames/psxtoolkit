@tool
extends VBoxContainer
const MODEL = preload("res://addons/psx_toolkit/runtime/timeline_model.gd")
var segment: PSXSegment
var loaded_path: String = ""
var bindings: Dictionary = {}
var _base: Dictionary = {}
var _room: Node
var _view: SubViewport
var _dialogue: Label
var _events: Label
var _default_camera: Node

func _ready() -> void:
	custom_minimum_size.x = 260
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(0, 150)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(frame)
	_view = SubViewport.new()
	_view.size = Vector2i(426, 240)
	_view.own_world_3d = true
	_view.world_2d = World2D.new()
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	var screen := TextureRect.new()
	screen.texture = _view.get_texture()
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(screen)
	_dialogue = Label.new()
	_dialogue.position = Vector2(8, 162)
	_dialogue.size = Vector2(410, 70)
	_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue.add_theme_font_size_override("font_size", 12)
	_dialogue.add_theme_color_override("font_color", Color("fff0cb"))
	_dialogue.add_theme_color_override("font_shadow_color", Color.BLACK)
	_dialogue.add_theme_constant_override("shadow_offset_x", 1)
	_dialogue.add_theme_constant_override("shadow_offset_y", 1)
	frame.add_child(_dialogue)
	_events = Label.new()
	_events.custom_minimum_size = Vector2(0, 30)
	_events.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_events.add_theme_font_size_override("font_size", 11)
	add_child(_events)

func load_segment(value: PSXSegment) -> void:
	segment = value
	loaded_path = value.room_path if value != null else ""
	bindings.clear()
	_base.clear()
	_default_camera = null
	if is_instance_valid(_room):
		_view.remove_child(_room)
		_room.free()
	_room = null
	if segment == null or not ResourceLoader.exists(segment.room_path, "PackedScene"):
		_events.text = "Choose a saved room scene to preview."
		return
	var packed := load(segment.room_path) as PackedScene
	if packed == null:
		return
	_room = packed.instantiate()
	_strip_scripts(_room)
	_view.add_child(_room)
	bindings = MODEL.targets(_room)
	for id in bindings:
		var node: Node = bindings[id]
		if node != null:
			_base[id] = MODEL.pose(node)
			if node is Camera2D or node is Camera3D:
				if _default_camera == null or id == segment.gameplay_camera_id:
					_default_camera = node
	seek(0)

func _strip_scripts(node: Node) -> void:
	# Saved visuals only. Never execute a room's gameplay or @tool scripts in preview.
	node.set_script(null)
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node is CollisionShape2D or node is CollisionPolygon2D or node is Marker2D or node is CollisionShape3D or node is CollisionPolygon3D or node is Marker3D:
		node.visible = false
	for child in node.get_children():
		_strip_scripts(child)

func seek(time: float) -> void:
	if segment == null or _room == null:
		return
	for id in _base:
		MODEL.restore(bindings.get(id), _base[id])
	MODEL.activate_camera(_default_camera)
	_dialogue.text = ""
	_events.text = "Preview only — events, flags and items do not execute."
	for clip in segment.ordered_clips():
		if clip == null or clip.start > time + 0.00001:
			continue
		if clip.is_motion():
			var node: Node = bindings.get(clip.target_id)
			MODEL.apply(clip, node, time)
			if clip.kind == PSXClip.Kind.CAMERA:
				MODEL.activate_camera(node)
		elif clip.kind == PSXClip.Kind.DIALOGUE and time < clip.end_time():
			_dialogue.text = clip.text
		elif clip.kind in [PSXClip.Kind.EVENT, PSXClip.Kind.FLAG, PSXClip.Kind.GIVE_ITEM]:
			_events.text = "Preview marker: " + clip.caption() + " (not fired)"
