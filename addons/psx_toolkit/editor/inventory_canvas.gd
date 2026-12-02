@tool
extends Control
signal section_selected(index: int)
signal section_moved(index: int, position: Vector2i)
var layout: PSXInventoryLayout
var provider
var selected := -1
var zoom := 1.25
var snap := 2
var view: PSXInventoryView
var overlay: Control
var _dragging := false
var _offset := Vector2.ZERO
var _position := Vector2i.ZERO
func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	view = PSXInventoryView.new()
	view.interactive = false
	add_child(view)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
func refresh() -> void:
	if view == null or layout == null: return
	custom_minimum_size = Vector2(layout.canvas_size) * zoom
	view.layout = layout
	view.provider = provider
	view.scale = Vector2.ONE * zoom
	view.rebuild()
	overlay.size = custom_minimum_size
	overlay.queue_redraw()
func _draw_overlay() -> void:
	if layout == null: return
	for index in layout.sections.size():
		var section := layout.sections[index]
		var position := Vector2(_position) if _dragging and index == selected else Vector2(section.position)
		var rect := Rect2(position * zoom, Vector2(section.extent()) * zoom)
		overlay.draw_rect(rect, Color("8bd9c8") if index == selected else Color(0.7, 0.85, 1, 0.2), false, 2 if index == selected else 1)
func _gui_input(event: InputEvent) -> void:
	if layout == null: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			grab_focus()
			var point: Vector2 = event.position / zoom
			selected = -1
			for index in range(layout.sections.size() - 1, -1, -1):
				var section := layout.sections[index]
				if Rect2(Vector2(section.position), Vector2(section.extent())).has_point(point):
					selected = index
					_offset = point - Vector2(section.position)
					_position = section.position
					_dragging = true
					break
			section_selected.emit(selected)
		else:
			if _dragging:
				_dragging = false
				section_moved.emit(selected, _position)
				refresh()
		overlay.queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var point: Vector2 = event.position / zoom - _offset
		var extent := layout.sections[selected].extent()
		_position = Vector2i(clampi(roundi(point.x / snap) * snap, 0, maxi(0, layout.canvas_size.x - extent.x)), clampi(roundi(point.y / snap) * snap, 0, maxi(0, layout.canvas_size.y - extent.y)))
		view.panels[selected].position = _position
		overlay.queue_redraw()
		accept_event()
	elif event is InputEventKey and event.pressed and selected >= 0:
		var direction := Vector2i.ZERO
		match event.keycode:
			KEY_LEFT: direction = Vector2i.LEFT
			KEY_RIGHT: direction = Vector2i.RIGHT
			KEY_UP: direction = Vector2i.UP
			KEY_DOWN: direction = Vector2i.DOWN
			KEY_ESCAPE:
				_dragging = false
				refresh()
		if direction != Vector2i.ZERO:
			var section := layout.sections[selected]
			var next := section.position + direction * (8 if event.shift_pressed else 1)
			next = next.clamp(Vector2i.ZERO, (layout.canvas_size - section.extent()).max(Vector2i.ZERO))
			section_moved.emit(selected, next)
		accept_event()
