@tool
class_name PSXInventoryView
extends Control
## Provider contract: catalog(), count(id), equipped(slot). No game mutations here.
signal equip_requested(item: PSXItem, slot: StringName)
signal selection_changed(item: PSXItem)
var layout: PSXInventoryLayout
var provider
var interactive := true
var selected: PSXItem
var pages := {}
var panels: Array[Control] = []
var _detail_panels: Array[Control] = []
var _focus_key := ""
var slot_buttons: Array[Button] = []

func _init() -> void:
	# Keep the authoring preview independent of the editor's font and margins.
	theme = ThemeDB.get_default_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	panels.clear()
	_detail_panels.clear()
	slot_buttons.clear()
	if layout == null or provider == null: return
	size = layout.canvas_size
	var bg := ColorRect.new()
	bg.size = layout.canvas_size
	bg.color = layout.background
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	if layout.background_texture != null:
		_picture(self, layout.background_texture, Rect2(Vector2.ZERO, layout.canvas_size))
	_label(self, layout.title, Vector2(8, 4), Vector2(layout.canvas_size.x - 16, 14), 11, layout.accent_color)
	for index in layout.sections.size():
		var section := layout.sections[index]
		if section == null: continue
		var panel := Panel.new()
		panel.position = section.position
		panel.size = section.extent()
		panel.clip_contents = true
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", layout.panel_style if layout.panel_style != null else _style(layout.panel_color, layout.border_color))
		add_child(panel)
		panels.append(panel)
		if section.kind != PSXInventorySection.Kind.COUNTER:
			_label(panel, section.title, Vector2(4, 3), Vector2(panel.size.x - 8, 12), 9, layout.accent_color)
		match section.kind:
			PSXInventorySection.Kind.GRID: _grid(panel, section, index)
			PSXInventorySection.Kind.EQUIPMENT: _equipment(panel, section, index)
			PSXInventorySection.Kind.DETAILS: _detail_panels.append(panel)
			PSXInventorySection.Kind.COUNTER:
				_label(panel, "%s  %d" % [section.title, provider.count(section.counter_item)], Vector2(4, 3), panel.size - Vector2(8, 5), 10, layout.text_color)
			PSXInventorySection.Kind.PORTRAIT:
				if section.texture != null: _picture(panel, section.texture, Rect2(Vector2(4, 16), panel.size - Vector2(8, 20)))
	if selected == null:
		for button in slot_buttons:
			if button.has_meta("item"):
				selected = button.get_meta("item")
				break
	_update_details()
	if not interactive: _ignore_input(self)

func items_for(section: PSXInventorySection) -> Array[PSXItem]:
	var result: Array[PSXItem] = []
	for id in provider.catalog():
		var item: PSXItem = provider.catalog()[id]
		if provider.count(id) > 0 and section.accepts(item): result.append(item)
	return result

func _grid(panel: Control, section: PSXInventorySection, index: int) -> void:
	var items := items_for(section)
	var count := maxi(1, section.slot_count)
	var total := maxi(1, ceili(float(items.size()) / count))
	var page := clampi(int(pages.get(index, 0)), 0, total - 1)
	pages[index] = page
	for slot in count:
		var at := page * count + slot
		var item: PSXItem = items[at] if at < items.size() else null
		_cell(panel, section, slot, item, "%d:%d" % [index, slot])
	var bottom := panel.size.y - 12
	var caption := _label(panel, "%d / %d" % [page + 1, total], Vector2(20, bottom), Vector2(panel.size.x - 40, 10), 8, layout.text_color)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if total == 1: return
	for direction in [-1, 1]:
		var button := Button.new()
		button.text = "<" if direction < 0 else ">"
		button.position = Vector2(3 if direction < 0 else panel.size.x - 18, bottom - 1)
		button.size = Vector2(15, 11)
		button.add_theme_font_size_override("font_size", 8)
		button.add_theme_stylebox_override("normal", _style(layout.slot_color, layout.border_color))
		button.disabled = total == 1
		button.pressed.connect(func():
			pages[index] = posmod(page + direction, total)
			rebuild()
			focus_first()
		)
		panel.add_child(button)

func _equipment(panel: Control, section: PSXInventorySection, index: int) -> void:
	for slot in section.equipment_slots.size():
		var key := section.equipment_slots[slot]
		var button := _cell(panel, section, slot, provider.equipped(key), "%d:%d" % [index, slot], false)
		button.tooltip_text = str(key).capitalize() + " slot" + (": " + provider.equipped(key).display_name if provider.equipped(key) != null else " (empty)")
		var badge := _label(button, str(key).left(1).to_upper(), Vector2(2, 1), Vector2(8, 9), 8, layout.accent_color)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _cell(panel: Control, section: PSXInventorySection, slot: int, item: PSXItem, key: String, show_equipped := true) -> Button:
	var cols := maxi(1, section.columns)
	var button := Button.new()
	button.position = Vector2(4 + (slot % cols) * (section.cell_size + section.gap), 17 + (slot / cols) * (section.cell_size + section.gap))
	button.size = Vector2.ONE * section.cell_size
	button.clip_contents = true
	button.add_theme_stylebox_override("normal", layout.slot_style if layout.slot_style != null else _style(layout.slot_color, layout.border_color.darkened(0.25)))
	button.add_theme_stylebox_override("disabled", layout.slot_style if layout.slot_style != null else _style(layout.slot_color, layout.border_color.darkened(0.25)))
	button.add_theme_stylebox_override("hover", _style(layout.slot_color.lightened(0.2), layout.accent_color))
	button.add_theme_stylebox_override("pressed", _style(layout.slot_color.lightened(0.3), layout.accent_color))
	button.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), layout.accent_color, 2))
	button.set_meta("item", item)
	button.set_meta("focus_key", key)
	panel.add_child(button)
	slot_buttons.append(button)
	if item == null:
		button.disabled = true
		return button
	if item.icon != null: _picture(button, item.icon, Rect2(Vector2(3, 2), Vector2(section.cell_size - 6, section.cell_size - 4)))
	else: _label(button, item.display_name.left(2), Vector2(3, 5), Vector2(section.cell_size - 6, 12), 9, layout.text_color)
	var quantity: int = provider.count(item.id)
	if quantity > 1:
		var amount := _label(button, str(quantity), Vector2(1, section.cell_size - 10), Vector2(section.cell_size - 3, 10), 8, Color.WHITE)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.add_theme_color_override("font_shadow_color", Color.BLACK)
		amount.add_theme_constant_override("shadow_offset_x", 1)
		amount.add_theme_constant_override("shadow_offset_y", 1)
	var slot_name := item_slot(item)
	if show_equipped and slot_name != &"" and provider.equipped(slot_name) == item:
		_label(button, "*", Vector2(2, 0), Vector2(7, 10), 9, layout.accent_color)
	button.tooltip_text = item.display_name
	button.focus_entered.connect(func(): _select(item); _focus_key = key)
	button.mouse_entered.connect(func(): _select(item))
	button.pressed.connect(func():
		_select(item)
		_focus_key = key
		if slot_name != &"": equip_requested.emit(item, slot_name)
	)
	return button

func _select(item: PSXItem) -> void:
	selected = item
	_update_details()
	selection_changed.emit(item)

func _update_details() -> void:
	for panel in _detail_panels:
		for child in panel.get_children():
			if child.has_meta("detail"):
				panel.remove_child(child)
				child.queue_free()
		if selected == null: continue
		var nodes: Array[Control] = []
		if selected.icon != null: nodes.append(_picture(panel, selected.icon, Rect2(5, 18, 30, 32)))
		var name_label := _label(panel, selected.display_name, Vector2(40, 18), Vector2(panel.size.x - 45, 32), 10, layout.accent_color)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nodes.append(name_label)
		var stats := ""
		if selected.behavior != null:
			for property in selected.behavior.get_property_list():
				if property.name == "damage": stats += "ATK %d  " % selected.behavior.get("damage")
				if property.name == "defense": stats += "DEF %d  " % selected.behavior.get("defense")
				if property.name == "healing": stats += "HEAL %d  " % selected.behavior.get("healing")
		var description := _label(panel, selected.description, Vector2(5, 54), Vector2(panel.size.x - 10, maxf(10, panel.size.y - 73)), 9, layout.text_color)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.clip_text = true
		nodes.append(description)
		nodes.append(_label(panel, stats if not stats.is_empty() else str(PSXItem.Category.keys()[selected.category]).capitalize(), Vector2(5, panel.size.y - 16), Vector2(panel.size.x - 10, 13), 9, layout.accent_color))
		for node in nodes: node.set_meta("detail", true)

func focus_first() -> void:
	if not interactive: return
	for button in slot_buttons:
		if not button.disabled and str(button.get_meta("focus_key")) == _focus_key:
			button.grab_focus()
			return
	for button in slot_buttons:
		if not button.disabled:
			button.grab_focus()
			return

static func item_slot(item: PSXItem) -> StringName:
	if item.category == PSXItem.Category.CONSUMABLE and item.behavior != null: return &"item"
	if item.category != PSXItem.Category.EQUIPMENT: return &""
	match item.equipment_kind:
		PSXItem.EquipmentKind.WEAPON: return &"weapon"
		PSXItem.EquipmentKind.ARMOR: return &"armor"
		PSXItem.EquipmentKind.ABILITY: return &"ability"
	return &""
static func _style(fill: Color, border: Color, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	return style
static func _label(parent: Control, text: String, position: Vector2, dimensions: Vector2, pixels: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.clip_text = true
	label.position = position
	label.size = dimensions
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_constant_override("line_spacing", 0)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
static func _picture(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.position = rect.position
	image.size = rect.size
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	return image
static func _ignore_input(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.focus_mode = Control.FOCUS_NONE
	for child in node.get_children(): _ignore_input(child)
