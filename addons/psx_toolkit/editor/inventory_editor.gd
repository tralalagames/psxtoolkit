@tool
extends VBoxContainer
const DESIGN = preload("res://addons/psx_toolkit/editor/ui.gd")
const CANVAS = preload("res://addons/psx_toolkit/editor/inventory_canvas.gd")
const DATA = preload("res://addons/psx_toolkit/editor/inventory_preview_data.gd")
var undo: EditorUndoRedoManager
var layout: PSXInventoryLayout
var selected := -1
var canvas: Control
var _sections: ItemList
var _form: VBoxContainer
var _status: Label
var _title: LineEdit
var _updating := false
var _open_dialog: EditorFileDialog
var _save_dialog: EditorFileDialog
var _preset: OptionButton
var _width: SpinBox
var _height: SpinBox
func _ready() -> void:
	custom_minimum_size.y = 440
	var top := HFlowContainer.new()
	add_child(top)
	_title = LineEdit.new()
	_title.custom_minimum_size.x = 150
	top.add_child(_title)
	_title.focus_exited.connect(func():
		if layout != null and _title.text != layout.title: _change(layout, {"title": _title.text}, "Rename inventory")
	)
	_preset = OptionButton.new()
	for title in ["Categorized", "Single grid", "Equipment + bag"]: _preset.add_item(title)
	top.add_child(_preset)
	_button(top, "New layout", func(): edit(PSXInventoryLayout.create(_preset.selected)))
	_button(top, "Open", func(): _open_dialog.popup_centered_ratio(0.6))
	_button(top, "Save", _save)
	_button(top, "Theme / advanced", func():
		if layout != null: DESIGN.inspect_resource(layout)
	)
	_button(top, "Refresh", _refresh)
	_button(top, "Assign to selected Inventory", _assign)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(body)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 145
	body.add_child(left)
	_sections = ItemList.new()
	_sections.custom_minimum_size = Vector2(145, 230)
	_sections.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sections.item_selected.connect(_select)
	left.add_child(_sections)
	_button(left, "+ Section", _add)
	_button(left, "Duplicate", _duplicate)
	_button(left, "Remove", _remove)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(460, 365)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	canvas = CANVAS.new()
	canvas.provider = DATA.new()
	canvas.section_selected.connect(_select)
	canvas.section_moved.connect(_move)
	scroll.add_child(canvas)
	var properties := ScrollContainer.new()
	properties.custom_minimum_size = Vector2(240, 365)
	body.add_child(properties)
	_form = VBoxContainer.new()
	_form.custom_minimum_size.x = 225
	properties.add_child(_form)
	var options := HFlowContainer.new()
	add_child(options)
	_label(options, "Canvas pixels")
	_width = _spin(options, 426, 160, 1920, func(value):
		if layout != null: _change(layout, {"canvas_size": Vector2i(int(value), layout.canvas_size.y)}, "Resize inventory canvas")
	)
	_height = _spin(options, 240, 120, 1080, func(value):
		if layout != null: _change(layout, {"canvas_size": Vector2i(layout.canvas_size.x, int(value))}, "Resize inventory canvas")
	)
	_label(options, "Zoom")
	_spin(options, 1.25, 0.5, 3, func(value): canvas.zoom = value; canvas.refresh(), 0.25)
	_label(options, "Snap")
	_spin(options, 2, 1, 16, func(value): canvas.snap = int(value))
	_label(options, "Drag sections; arrow keys nudge; Shift = 8 pixels.")
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	_open_dialog = _dialog(EditorFileDialog.FILE_MODE_OPEN_FILE, _open)
	_save_dialog = _dialog(EditorFileDialog.FILE_MODE_SAVE_FILE, _save_at)
	edit(PSXInventoryLayout.create())
func edit(value: PSXInventoryLayout) -> void:
	layout = value
	selected = 0 if not layout.sections.is_empty() else -1
	_refresh()
func _refresh(rebuild_form := true) -> void:
	if canvas == null or layout == null: return
	_updating = true
	_title.text = layout.title
	_width.set_value_no_signal(layout.canvas_size.x)
	_height.set_value_no_signal(layout.canvas_size.y)
	_sections.clear()
	for section in layout.sections: _sections.add_item(section.title)
	selected = clampi(selected, -1, layout.sections.size() - 1)
	if selected >= 0: _sections.select(selected)
	canvas.layout = layout
	canvas.selected = selected
	canvas.refresh()
	if rebuild_form: _fields()
	var issues := layout.validate()
	_status.text = "Saved layout: " + layout.resource_path if not layout.resource_path.is_empty() else "Unsaved layout. Save as a .tres resource."
	if not issues.is_empty(): _status.text = "; ".join(issues)
	_updating = false
func _select(index: int) -> void:
	selected = index
	canvas.selected = selected
	canvas.overlay.queue_redraw()
	if selected >= 0: _sections.select(selected)
	else: _sections.deselect_all()
	_fields()
func _fields() -> void:
	for child in _form.get_children():
		_form.remove_child(child)
		child.queue_free()
	if selected < 0 or layout == null: return
	var section := layout.sections[selected]
	var title := LineEdit.new()
	title.text = section.title
	_form.add_child(title)
	title.focus_exited.connect(func():
		if title.text != section.title: _change(section, {"title": title.text}, "Rename inventory section")
	)
	_option("Section type", PSXInventorySection.Kind.keys(), section.kind, func(value): _change(section, {"kind": value}, "Set inventory section type", true))
	if section.kind == PSXInventorySection.Kind.GRID:
		_option("Inventory filter", PSXInventorySection.Filter.keys(), section.filter, func(value): _change(section, {"filter": value}, "Filter inventory section"))
		_property("Visible slots / page", section, "slot_count", 1, 96)
	if section.kind in [PSXInventorySection.Kind.GRID, PSXInventorySection.Kind.EQUIPMENT]:
		_property("Columns", section, "columns", 1, 16)
		_property("Slot pixels", section, "cell_size", 12, 96)
		_property("Gap pixels", section, "gap", 0, 16)
	else:
		_vector("Panel size", section, "panel_size", 12, 1920)
	_vector("Position", section, "position", 0, 1920)
	if section.kind == PSXInventorySection.Kind.COUNTER:
		var id := LineEdit.new()
		id.placeholder_text = "Item ID to count"
		id.text = section.counter_item
		id.focus_exited.connect(func():
			if id.text != str(section.counter_item): _change(section, {"counter_item": StringName(id.text)}, "Set inventory counter")
		)
		_form.add_child(id)
	_button(_form, "Section advanced / art", func(): DESIGN.inspect_resource(section))
	for property in ["background", "panel_color", "border_color", "slot_color", "accent_color", "text_color"]:
		var row := HBoxContainer.new()
		_form.add_child(row)
		_label(row, property.capitalize())
		var picker := ColorPickerButton.new()
		picker.custom_minimum_size.x = 55
		picker.color = layout.get(property)
		picker.color_changed.connect(func(value): _change(layout, {property: value}, "Style inventory"))
		row.add_child(picker)
func _change(resource: Resource, values: Dictionary, description: String, rebuild_form := false) -> void:
	if _updating or layout == null: return
	undo.create_action(description, UndoRedo.MERGE_DISABLE, layout)
	for key in values:
		undo.add_do_property(resource, key, values[key])
		undo.add_undo_property(resource, key, resource.get(key))
	undo.add_do_method(resource, "emit_changed")
	undo.add_undo_method(resource, "emit_changed")
	undo.add_do_method(self, "_refresh", rebuild_form)
	undo.add_undo_method(self, "_refresh")
	undo.commit_action()
	_status.text = "Edited. Save to update every scene using this layout."
func _move(index: int, position: Vector2i) -> void:
	if layout.sections[index].position != position:
		_change(layout.sections[index], {"position": position}, "Move inventory section", true)
func _add() -> void:
	var next: Array[PSXInventorySection] = layout.sections.duplicate()
	var section := PSXInventorySection.new()
	section.position = Vector2i(12, 24)
	next.append(section)
	selected = next.size() - 1
	_change(layout, {"sections": next}, "Add inventory section", true)
func _duplicate() -> void:
	if selected < 0: return
	var next: Array[PSXInventorySection] = layout.sections.duplicate()
	var copy := next[selected].duplicate(true) as PSXInventorySection
	copy.position = (copy.position + Vector2i(4, 4)).clamp(Vector2i.ZERO, (layout.canvas_size - copy.extent()).max(Vector2i.ZERO))
	next.append(copy)
	selected = next.size() - 1
	_change(layout, {"sections": next}, "Duplicate inventory section", true)
func _remove() -> void:
	if selected < 0: return
	var next: Array[PSXInventorySection] = layout.sections.duplicate()
	next.remove_at(selected)
	selected = -1
	_change(layout, {"sections": next}, "Remove inventory section", true)
func _save() -> void:
	if layout.resource_path.begins_with("res://") and not layout.resource_path.contains("::"): _save_at(layout.resource_path)
	else:
		_save_dialog.current_file = "inventory_layout.tres"
		_save_dialog.popup_centered_ratio(0.6)
func _save_at(path: String) -> void:
	var issues := layout.validate()
	if not issues.is_empty():
		_status.text = "Fix before saving: " + "; ".join(issues)
		return
	var error := ResourceSaver.save(layout, path, ResourceSaver.FLAG_CHANGE_PATH)
	_status.text = "Saved " + path if error == OK else error_string(error)
	EditorInterface.get_resource_filesystem().scan()
func _open(path: String) -> void:
	var value := load(path) as PSXInventoryLayout
	if value == null: _status.text = "Choose a PSXInventoryLayout resource."
	else: edit(value)
func _assign() -> void:
	var nodes := EditorInterface.get_selection().get_selected_nodes()
	if nodes.size() != 1 or not nodes[0] is PSXAdventureInventory:
		_status.text = "Select the player's Inventory component in the Scene tree first."
		return
	var node := nodes[0]
	undo.create_action("Assign inventory layout", UndoRedo.MERGE_DISABLE, node)
	undo.add_do_property(node, "layout", layout)
	undo.add_undo_property(node, "layout", node.layout)
	undo.add_do_method(self, "_mark_scene")
	undo.add_undo_method(self, "_mark_scene")
	undo.commit_action()
	_status.text = "Layout assigned. Save the player scene."
func _mark_scene() -> void: EditorInterface.mark_scene_as_unsaved()
func _property(title: String, section: Resource, key: String, minimum: int, maximum: int) -> void:
	_label(_form, title)
	_spin(_form, section.get(key), minimum, maximum, func(value): _change(section, {key: int(value)}, "Set inventory " + key))
func _vector(title: String, section: Resource, key: String, minimum: int, maximum: int) -> void:
	_label(_form, title)
	var row := HBoxContainer.new()
	_form.add_child(row)
	var value: Vector2i = section.get(key)
	_spin(row, value.x, minimum, maximum, func(v): _change(section, {key: Vector2i(int(v), section.get(key).y)}, "Set inventory " + key))
	_spin(row, value.y, minimum, maximum, func(v): _change(section, {key: Vector2i(section.get(key).x, int(v))}, "Set inventory " + key))
func _option(title: String, choices: Array, value: int, changed: Callable) -> void:
	_label(_form, title)
	var picker := OptionButton.new()
	for choice in choices: picker.add_item(str(choice).capitalize())
	picker.select(value)
	picker.item_selected.connect(changed)
	_form.add_child(picker)
func _spin(parent: Node, value: float, minimum: float, maximum: float, changed: Callable, step := 1.0) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = step
	spin.value = value
	spin.custom_minimum_size.x = 70
	spin.value_changed.connect(changed)
	parent.add_child(spin)
	return spin
func _button(parent: Node, title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(callback)
	parent.add_child(button)
func _label(parent: Node, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 12)
	parent.add_child(label)
func _dialog(mode: EditorFileDialog.FileMode, callback: Callable) -> EditorFileDialog:
	var dialog := EditorFileDialog.new()
	dialog.file_mode = mode
	dialog.access = EditorFileDialog.ACCESS_RESOURCES
	dialog.add_filter("*.tres", "Inventory layouts")
	dialog.file_selected.connect(callback)
	add_child(dialog)
	return dialog
