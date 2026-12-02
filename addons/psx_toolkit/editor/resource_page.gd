@tool
extends HBoxContainer
## Friendly resource forms; changes participate in Godot's resource undo history.
const UI = preload("res://addons/psx_toolkit/editor/ui.gd")
var host: EditorPlugin
var game: PSXGameDefinition
var mode := "player"
var resource: Resource
var form: VBoxContainer
var preview: VBoxContainer
var status: Label
var controls := {}
var dirty := false
var _listening: PSXAdventureBinding
var _capture_dialog: ConfirmationDialog
var _capture_key := "key"

func _ready() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	form = UI.panel(scroll, 20)
	var side := ScrollContainer.new()
	side.custom_minimum_size.x = 245 * UI.scale()
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(side)
	preview = UI.panel(side, 18)
	_capture_dialog = ConfirmationDialog.new()
	_capture_dialog.title = "Change binding"
	_capture_dialog.dialog_text = "Press a key or controller button. Escape cancels."
	_capture_dialog.get_ok_button().hide()
	_capture_dialog.canceled.connect(func(): _listening = null)
	_capture_dialog.window_input.connect(_input)
	add_child(_capture_dialog)

func edit_game(value: PSXGameDefinition) -> void:
	game = value
	resource = null
	if game != null:
		if mode == "player": resource = game.player_settings
		else:
			var path := game.content_folder + ("/controls.tres" if mode == "controls" else "/save_profile.tres")
			if ResourceLoader.exists(path): resource = load(path)
	refresh()

func refresh() -> void:
	if form == null: return
	UI.clear(form); UI.clear(preview); controls.clear()
	if resource == null:
		UI.heading(form, "No game selected")
		UI.label(form, "Create or open a game to configure its systems.", 13, UI.MUTED, true)
		return
	var bar := UI.toolbar(form)
	UI.heading(bar, {"player": "Player settings", "controls": "Input profile", "saves": "Save configuration"}[mode])
	UI.spacer(bar)
	UI.button(bar, "Inspect resource in Godot", "external", func(): UI.inspect_resource(resource), true)
	UI.button(bar, "Save settings", "save", save, false, true)
	if mode == "controls":
		_bindings()
	else:
		var allowed: Array = resource.visible_fields() if mode == "player" else ["game_id", "slot_count", "currency_id", "currency_title", "menu_title"]
		for group in ["Health & resources", "Movement", "Combat & camera", "Party & progression", "Save configuration"]:
			var grid: GridContainer
			for property in resource.get_property_list():
				if property.name not in allowed or property.name in ["starting_items", "starting_quantities"]: continue
				if _field_group(property.name) != group: continue
				if grid == null:
					UI.heading(form, group)
					grid = GridContainer.new(); grid.columns = 1 if group == "Party & progression" else 2; grid.add_theme_constant_override("h_separation", 18 * UI.scale()); grid.add_theme_constant_override("v_separation", 14 * UI.scale()); form.add_child(grid)
				_field(property, grid)
		if mode == "player": _loadout()
		if mode == "saves": _save_objects()
	status = UI.label(form, "Edits are shared by this game's rooms. Save to write them to disk.", 11, UI.MUTED, true)
	_update_preview()

func _field_group(key: String) -> String:
	if mode == "saves": return "Save configuration"
	if key in ["maximum_health", "starting_health", "maximum_mana", "maximum_stamina", "starting_lives", "inventory_capacity"]: return "Health & resources"
	if key in ["walk_speed", "run_speed", "jump_height", "gravity", "jump_enabled", "run_enabled", "tackle_enabled", "focus_speed_multiplier"]: return "Movement"
	if key.begins_with("party"): return "Party & progression"
	return "Combat & camera"

func _field(property: Dictionary, parent: Node) -> void:
	var key: String = property.name
	var value: Variant = resource.get(key)
	var row := VBoxContainer.new(); row.size_flags_horizontal = SIZE_EXPAND_FILL; parent.add_child(row)
	UI.label(row, key.capitalize(), 12, UI.MUTED)
	if property.type == TYPE_BOOL:
		var check := CheckBox.new(); check.text = "Enabled"; check.button_pressed = value
		row.add_child(check); controls[key] = check
		check.toggled.connect(func(next): change({key: next}))
	elif property.type in [TYPE_INT, TYPE_FLOAT]:
		var spin := SpinBox.new(); spin.min_value = -10000; spin.max_value = 100000; spin.step = 1 if property.type == TYPE_INT else 0.1
		if property.hint == PROPERTY_HINT_RANGE:
			var limits: PackedStringArray = property.hint_string.split(",")
			spin.min_value = float(limits[0]); spin.max_value = float(limits[1])
			if limits.size() > 2: spin.step = float(limits[2])
		spin.value = value; row.add_child(spin); controls[key] = spin
		spin.value_changed.connect(func(next):
			var changes := {key: int(next) if property.type == TYPE_INT else next}
			if key == "maximum_health" and resource.starting_health > next: changes.starting_health = int(next)
			if key == "starting_health": changes.starting_health = mini(int(next), resource.maximum_health)
			change(changes)
		)
	elif property.type in [TYPE_STRING, TYPE_STRING_NAME]:
		var edit := LineEdit.new(); edit.text = str(value); row.add_child(edit); controls[key] = edit
		edit.text_submitted.connect(func(next): change({key: StringName(next) if property.type == TYPE_STRING_NAME else next}))
		edit.focus_exited.connect(func():
			if str(resource.get(key)) != edit.text: change({key: StringName(edit.text) if property.type == TYPE_STRING_NAME else edit.text})
		)
	else:
		UI.button(row, "Edit %s in Inspector (%d entries)" % [key.capitalize(), value.size() if value is Array else 0], "external", func(): UI.inspect_resource(resource))

func _save_objects() -> void:
	UI.heading(form, "Save objects in the open room")
	var root := EditorInterface.get_edited_scene_root()
	var found := false
	if root != null:
		for node in root.find_children("*", "Node", true, false):
			if node.get("chapter") == null: continue
			found = true
			var row := UI.toolbar(form)
			UI.label(row, str(node.name), 12).size_flags_horizontal = SIZE_EXPAND_FILL
			UI.button(row, "Edit save object", "external", func():
				EditorInterface.set_distraction_free_mode(false)
				EditorInterface.get_selection().clear(); EditorInterface.get_selection().add_node(node); UI.inspect_node(node)
			)
	if not found: UI.label(form, "Open a room containing a save object to edit its chapter text and interaction.", 12, UI.MUTED, true)

func _loadout() -> void:
	UI.heading(form, "Starting inventory")
	for i in resource.starting_items.size():
		var item: PSXItem = resource.starting_items[i]
		var row := UI.toolbar(form)
		var image := TextureRect.new(); image.texture = item.icon if item != null else UI.icon("bag"); image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; image.custom_minimum_size = Vector2(34, 34) * UI.scale(); row.add_child(image)
		UI.label(row, item.display_name if item != null else "Missing item").size_flags_horizontal = SIZE_EXPAND_FILL
		var count := SpinBox.new(); count.min_value = 1; count.max_value = 99999; count.value = resource.starting_quantities[i] if i < resource.starting_quantities.size() else 1; row.add_child(count)
		count.value_changed.connect(func(next):
			var quantities: Array[int] = resource.starting_quantities.duplicate(); quantities.resize(resource.starting_items.size()); quantities[i] = int(next); change({"starting_quantities": quantities})
		)
		UI.button(row, "Remove starting item", "trash", func():
			var items: Array[PSXItem] = resource.starting_items.duplicate(); var counts: Array[int] = resource.starting_quantities.duplicate()
			items.remove_at(i)
			if i < counts.size(): counts.remove_at(i)
			change({"starting_items": items, "starting_quantities": counts}); refresh()
		, true)
	UI.button(form, "Add items from the item library", "plus", func(): host._workspace.tabs.current_tab = 1)

func _bindings() -> void:
	var item: PSXAdventureBinding
	var ability: PSXAdventureBinding
	for binding in resource.bindings:
		if str(binding.action).ends_with("_item"): item = binding
		if str(binding.action).ends_with("_ability"): ability = binding
	if item != null and ability != null:
		UI.button(form, "Swap item / ability buttons", "controls", func(): swap_buttons(item, ability))
	UI.label(form, "Select a key or controller binding to remap it. Axis and mouse bindings stay available in Advanced.", 12, UI.MUTED, true)
	for binding in resource.bindings:
		if binding == null: continue
		var row := UI.toolbar(form)
		var title := UI.label(row, binding.title, 12); title.size_flags_horizontal = SIZE_EXPAND_FILL; title.clip_text = true; title.tooltip_text = binding.title
		var key := OS.get_keycode_string(binding.key) if binding.key != KEY_NONE else "Unbound"
		if binding.alternate_key != KEY_NONE: key += " / " + OS.get_keycode_string(binding.alternate_key)
		var keys := UI.button(row, key, "controls", func(): _listen(binding, "key")); keys.custom_minimum_size.x = 112 * UI.scale()
		var pad := UI.button(row, button_name(binding), "controls", func(): _listen(binding, "button")); pad.custom_minimum_size.x = 125 * UI.scale()
		UI.button(row, "Advanced: alternate key, mouse and axis", "settings", func(): UI.inspect_resource(binding), true)

static func button_name(binding: PSXAdventureBinding) -> String:
	var names := ["A / Cross", "B / Circle", "X / Square", "Y / Triangle", "Back / Select", "Guide", "Start", "Left stick", "Right stick", "LB / L1", "RB / R1", "D-pad up", "D-pad down", "D-pad left", "D-pad right"]
	if binding.button >= 0 and binding.button < names.size(): return names[binding.button]
	return "Axis %d %s" % [binding.axis, "+" if binding.axis_direction > 0 else "−"] if binding.axis != JOY_AXIS_INVALID else "Unbound"

func _listen(binding: PSXAdventureBinding, key: String) -> void:
	_listening = binding; _capture_key = key
	_capture_dialog.dialog_text = "Press a keyboard key for " + binding.title if key == "key" else "Press a controller button for " + binding.title
	_capture_dialog.popup_centered(Vector2i(390, 140) * UI.scale())

func _input(event: InputEvent) -> void:
	if _listening == null or not _capture_dialog.visible: return
	var value := -1
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE: _listening = null; _capture_dialog.hide(); return
		if _capture_key == "key": value = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if event is InputEventJoypadButton and event.pressed and _capture_key == "button": value = event.button_index
	if value < 0: return
	var history := host.get_undo_redo(); history.create_action("Remap " + _listening.title, UndoRedo.MERGE_DISABLE, resource)
	history.add_do_property(_listening, _capture_key, value); history.add_undo_property(_listening, _capture_key, _listening.get(_capture_key))
	history.add_do_method(self, "_binding_changed"); history.add_undo_method(self, "_binding_changed"); history.commit_action()
	_listening = null; dirty = true; _capture_dialog.hide(); get_viewport().set_input_as_handled()

func swap_buttons(item: PSXAdventureBinding, ability: PSXAdventureBinding) -> void:
	var history := host.get_undo_redo(); history.create_action("Swap item and ability buttons", UndoRedo.MERGE_DISABLE, resource)
	history.add_do_property(item, "button", ability.button); history.add_do_property(ability, "button", item.button)
	history.add_undo_property(item, "button", item.button); history.add_undo_property(ability, "button", ability.button)
	history.add_do_method(self, "_binding_changed"); history.add_undo_method(self, "_binding_changed"); history.commit_action(); dirty = true

func _binding_changed() -> void:
	resource.emit_changed(); dirty = true; refresh()

func change(values: Dictionary) -> void:
	var history := host.get_undo_redo(); history.create_action("Edit " + mode + " settings", UndoRedo.MERGE_DISABLE, resource)
	for key in values:
		history.add_do_property(resource, key, values[key]); history.add_undo_property(resource, key, resource.get(key))
	history.add_do_method(self, "_sync"); history.add_undo_method(self, "_sync"); history.commit_action(); dirty = true

func _sync() -> void:
	dirty = true
	resource.emit_changed()
	for key in controls:
		var control: Control = controls[key]
		if control is SpinBox: control.set_value_no_signal(resource.get(key))
		elif control is CheckBox: control.set_pressed_no_signal(resource.get(key))
		elif control is LineEdit: control.text = str(resource.get(key))
	_update_preview()
	if status != null: status.text = "Edited. Save settings to keep these changes."

func _update_preview() -> void:
	UI.clear(preview)
	if mode == "player":
		UI.picture(preview, PSXGameDefinition.GENRES.find(game.genre), 135)
		UI.heading(preview, "Starting state")
		if "maximum_health" in resource.visible_fields():
			var health := ProgressBar.new(); health.max_value = resource.maximum_health; health.value = resource.starting_health; health.show_percentage = false; health.custom_minimum_size.y = 10 * UI.scale(); preview.add_child(health)
			UI.label(preview, "%d / %d HP" % [resource.starting_health, resource.maximum_health])
		UI.label(preview, "The same shared settings appear on PlayerManager in the Godot Inspector.", 12, UI.MUTED, true)
		UI.button(preview, "Select PlayerManager", "person", host._select_player_manager)
	elif mode == "controls":
		UI.heading(preview, "Actions, not buttons")
		UI.label(preview, "Item and ability logic stays the same when you remap their controls. Changes take effect when you next run the game.", 12, UI.MUTED, true)
		if resource.has_method("validate"):
			var issues: PackedStringArray = resource.validate()
			UI.label(preview, "\n".join(issues) if not issues.is_empty() else "All actions are bound.", 12, UI.MUTED, true)
	else:
		UI.heading(preview, "Save slot preview")
		UI.label(preview, "Sample presentation · no save is written", 11, UI.MUTED, true)
		var slot := UI.panel(preview)
		UI.label(slot, "SLOT 01", 11, UI.ACCENT)
		UI.heading(slot, "Chapter 1:\nUnlocked memories")
		UI.label(slot, "Current room · 01:42:18", 11, UI.MUTED)
		var settings := game.player_settings
		UI.label(slot, "%d / %d HP" % [settings.starting_health, settings.maximum_health] if settings != null else "9 / 12 HP")
		UI.label(slot, "%s  1,240" % resource.currency_title, 12, Color("e7bd75"))
		var icons := UI.toolbar(slot)
		for symbol in ["key", "magic", "sword"]:
			var texture := TextureRect.new(); texture.texture = UI.icon(symbol); texture.custom_minimum_size = Vector2(24,24); texture.modulate = Color("e7bd75"); icons.add_child(texture)
		UI.label(preview, "%d save slots\nInventory · equipment · abilities\nPuzzle flags · bosses · current room" % resource.slot_count, 12, UI.MUTED, true)
		UI.label(preview, "Save-point chapter text and recovery rules are configured on each room's save object.", 12, UI.MUTED, true)

func save() -> bool:
	if resource == null: return true
	if resource.has_method("validate") and mode != "controls":
		var issue: String = resource.validate()
		if not issue.is_empty(): status.text = issue; return false
	var error := ResourceSaver.save(resource, resource.resource_path)
	dirty = error != OK
	status.text = "Settings saved." if error == OK else error_string(error)
	return error == OK
