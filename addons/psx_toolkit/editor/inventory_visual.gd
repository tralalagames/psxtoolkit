@tool
extends "res://addons/psx_toolkit/editor/inventory_editor.gd"
const UI = preload("res://addons/psx_toolkit/editor/ui.gd")
var _canvas_scroll: ScrollContainer
var _zoom_control: SpinBox
func _ready() -> void:
	super._ready()
	var old_left := _sections.get_parent()
	var body := old_left.get_parent()
	var layers := UI.panel(body, 12); var layer_panel := layers.get_parent(); layer_panel.custom_minimum_size.x = 140 * UI.scale(); layer_panel.size_flags_horizontal = SIZE_FILL; body.move_child(layer_panel, 0)
	var header := UI.toolbar(layers); UI.label(header, "LAYERS", 11, UI.MUTED); UI.spacer(header); UI.button(header, "Add inventory section", "plus", _add, true)
	_sections.reparent(layers); _sections.custom_minimum_size.x = 110 * UI.scale()
	var layer_actions := UI.toolbar(layers)
	UI.button(layer_actions, "Duplicate section", "duplicate", _duplicate, true)
	UI.button(layer_actions, "Remove section", "trash", _remove, true)
	body.remove_child(old_left); old_left.queue_free()
	_canvas_scroll = canvas.get_parent(); _canvas_scroll.custom_minimum_size = Vector2(0, 260 * UI.scale()); _canvas_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	var center := CenterContainer.new(); center.size_flags_horizontal = SIZE_EXPAND_FILL; center.size_flags_vertical = SIZE_EXPAND_FILL; _canvas_scroll.add_child(center); canvas.reparent(center)
	var properties := _form.get_parent(); properties.custom_minimum_size = Vector2(220, 260) * UI.scale(); _form.custom_minimum_size.x = 195 * UI.scale()
	var inspector := UI.panel(properties, 12); _form.reparent(inspector); UI.label(inspector, "SECTION INSPECTOR", 11, UI.MUTED); inspector.move_child(inspector.get_child(-1), 0)
	_canvas_scroll.resized.connect(_fit_canvas)
	for child in _width.get_parent().get_children():
		if child is SpinBox and child != _width and child != _height:
			_zoom_control = child; _zoom_control.min_value = 0.3; _zoom_control.step = 0.01; break
	UI.button(get_child(0), "Fit canvas to available space", "grid", _fit_canvas, true)
	_fit_canvas.call_deferred()

func _fit_canvas() -> void:
	if layout == null or _canvas_scroll == null or _canvas_scroll.size.x < 30: return
	canvas.zoom = clampf(minf((_canvas_scroll.size.x - 24) / layout.canvas_size.x, (_canvas_scroll.size.y - 24) / layout.canvas_size.y), 0.3, 3)
	if _zoom_control != null: _zoom_control.set_value_no_signal(canvas.zoom)
	canvas.refresh()

func _refresh(rebuild_form := true) -> void:
	super._refresh(rebuild_form)
	if _canvas_scroll != null: _fit_canvas.call_deferred()

func _button(parent: Node, caption: String, callback: Callable) -> void:
	UI.tool(parent, caption, callback)

func _label(parent: Node, caption: String) -> void:
	UI.label(parent, caption, 12, UI.MUTED)
