@tool
extends RefCounted
## Shared visual language for the toolkit workspace. All dimensions use editor scale.
const BG := Color("171b20")
const PANEL := Color("20262d")
const LINE := Color("343d47")
const TEXT := Color("edf0f3")
const MUTED := Color("a4afbd")
const ACCENT := Color("8bd9c8")
const ART := "res://addons/psx_toolkit/editor/art/"
static var _icons: Dictionary = {}
static var _atlas: Texture2D

static func scale() -> float:
	return EditorInterface.get_editor_scale() if Engine.is_editor_hint() else 1.0

static func box(color: Color, border := LINE, padding := 8.0, radius := 5) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(roundi(radius * scale()))
	style.content_margin_left = padding * scale()
	style.content_margin_right = padding * scale()
	style.content_margin_top = padding * scale()
	style.content_margin_bottom = padding * scale()
	return style

static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = roundi(13 * scale())
	for type in ["Label", "Button", "LineEdit", "TextEdit", "OptionButton", "CheckBox", "ItemList"]:
		theme.set_color("font_color", type, TEXT)
		theme.set_color("font_hover_color", type, TEXT)
		theme.set_color("font_pressed_color", type, ACCENT)
		theme.set_color("font_disabled_color", type, MUTED.darkened(0.35))
	for type in ["Button", "OptionButton"]:
		theme.set_color("icon_normal_color", type, TEXT)
		theme.set_color("icon_hover_color", type, TEXT)
		theme.set_color("icon_pressed_color", type, ACCENT)
		theme.set_stylebox("normal", type, box(Color("29313a")))
		theme.set_stylebox("hover", type, box(Color("35404a"), Color("5b6b76")))
		theme.set_stylebox("pressed", type, box(Color("273f3d"), ACCENT))
		theme.set_stylebox("disabled", type, box(Color("20262d")))
		var focus := box(Color.TRANSPARENT, ACCENT, 0)
		focus.set_border_width_all(2)
		theme.set_stylebox("focus", type, focus)
		theme.set_constant("h_separation", type, roundi(8 * scale()))
	for type in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", type, box(Color("191f25")))
		theme.set_stylebox("focus", type, box(Color("191f25"), ACCENT))
	theme.set_stylebox("panel", "PanelContainer", box(PANEL, LINE, 14))
	theme.set_stylebox("panel", "TabContainer", box(BG, BG, 0, 0))
	theme.set_stylebox("panel", "ItemList", box(PANEL, LINE, 6))
	theme.set_stylebox("selected", "ItemList", box(Color("2b3b3b"), ACCENT, 6))
	theme.set_stylebox("selected_focus", "ItemList", box(Color("2b3b3b"), ACCENT, 6))
	theme.set_color("font_selected_color", "ItemList", ACCENT)
	theme.set_constant("v_separation", "ItemList", roundi(12 * scale()))
	for state in ["normal", "pressed", "hover", "disabled", "hover_pressed"]:
		theme.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	var fill := box(ACCENT, ACCENT, 0, 2); fill.set_border_width_all(0)
	theme.set_stylebox("fill", "ProgressBar", fill)
	var track := box(Color("303c3a"), Color("303c3a"), 0, 2); track.set_border_width_all(0)
	theme.set_stylebox("background", "ProgressBar", track)
	theme.set_constant("separation", "VBoxContainer", roundi(10 * scale()))
	theme.set_constant("separation", "HBoxContainer", roundi(10 * scale()))
	theme.set_stylebox("panel", "PopupPanel", box(PANEL, LINE, 12))
	return theme

static func icon(key: String) -> Texture2D:
	if not _icons.has(key):
		var path := ART + "icons/" + key + ".svg"
		_icons[key] = load(path) if ResourceLoader.exists(path) else null
	return _icons[key]

static func art(index: int) -> AtlasTexture:
	if _atlas == null: _atlas = load(ART + "genre-atlas.png")
	var texture := AtlasTexture.new()
	texture.atlas = _atlas
	var cell := _atlas.get_size() / Vector2(4, 5)
	texture.region = Rect2(Vector2(index % 4, floori(index / 4.0)) * cell, cell)
	texture.filter_clip = true
	return texture

static func picture(parent: Node, index: int, height := 120.0) -> TextureRect:
	var image := TextureRect.new()
	image.texture = art(index)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.custom_minimum_size.y = height * scale()
	image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	return image

static func label(parent: Node, text: String, font_size := 13, color := TEXT, wrap := false) -> Label:
	var control := Label.new()
	control.text = text
	control.add_theme_font_size_override("font_size", roundi(font_size * scale()))
	control.add_theme_color_override("font_color", color)
	if wrap: control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(control)
	return control

static func heading(parent: Node, text: String) -> Label:
	return label(parent, text, 17)

static func spacer(parent: Node) -> Control:
	var control := Control.new()
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(control)
	return control

static func panel(parent: Node, padding := 14.0) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", box(PANEL, LINE, padding))
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(frame)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_child(content)
	return content

static func button(parent: Node, caption: String, symbol: String, action: Callable, compact := false, primary := false) -> Button:
	var control := Button.new()
	control.text = "" if compact else caption
	control.tooltip_text = caption
	for property in control.get_property_list():
		if property.name == "accessibility_name": control.set("accessibility_name", caption); break
	control.icon = icon(symbol)
	control.expand_icon = true
	control.add_theme_constant_override("icon_max_width", roundi(18 * scale()))
	control.custom_minimum_size = Vector2(32, 32) * scale()
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not compact:
		control.custom_minimum_size.x = control.get_theme_default_font().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(13 * scale())).x + 44 * scale()
	control.focus_mode = Control.FOCUS_ALL
	control.pressed.connect(action)
	if primary:
		control.add_theme_stylebox_override("normal", box(ACCENT, ACCENT, 8))
		control.add_theme_color_override("font_color", Color("15302b"))
		control.add_theme_color_override("icon_normal_color", Color("15302b"))
	parent.add_child(control)
	return control

static func toolbar(parent: Node) -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", roundi(6 * scale()))
	parent.add_child(bar)
	return bar

static func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

static func tool(parent: Node, caption: String, action: Callable) -> Button:
	var key := "settings"
	var lower := caption.to_lower()
	if "room" in lower: key = "cube"
	if "open" in lower or "choose" in lower: key = "folder"
	if "save" in lower: key = "save"
	if "duplicate" in lower: key = "duplicate"
	if "remove" in lower or "clear" in lower: key = "trash"
	if "add" in lower or "new" in lower or caption.begins_with("+"): key = "plus"
	if "preview" in lower: key = "play"
	if "reload" in lower or "refresh" in lower: key = "redo"
	if "rewind" in lower: key = "rewind"
	if "validate" in lower: key = "check"
	if "inspect" in lower or "advanced" in lower: key = "external"
	return button(parent, caption, key, action, true)

static func inspect_resource(resource: Resource) -> void:
	EditorInterface.set_distraction_free_mode(false)
	EditorInterface.edit_resource(resource)

static func inspect_node(node: Node) -> void:
	EditorInterface.set_distraction_free_mode(false)
	EditorInterface.edit_node(node)
