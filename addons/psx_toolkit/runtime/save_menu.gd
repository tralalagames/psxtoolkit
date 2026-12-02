extends CanvasLayer
## Persistent modal UI: three visible cards, more slots available through pages.
var service: Node
var actor: Node
var chapter := ""
var load_only := false
var mode := "save"
var page := 0
var is_open := false
var previous_lock := false
var previous_pause := false
var screen: Control
var content: Control
var cards: Control
var status: Label
var heading: Label
var save_tab: Button
var load_tab: Button
var close_button: Button
var page_label: Label
var previous_page: Button
var next_page: Button
var confirmation: Panel
var confirm_text: Label
var confirm_yes: Button
var confirm_no: Button
var pending_slot := 0
var slot_buttons: Array[Button] = []

func _ready() -> void:
	_install_gamepad_navigation()
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 170
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	var shade := ColorRect.new()
	shade.color = Color("101b26")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(shade)
	content = Control.new()
	content.size = Vector2(426, 240)
	content.theme = ThemeDB.get_default_theme()
	content.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.add_child(content)
	heading = _label(content, "MEMORY SHRINE", Rect2(12, 6, 315, 17), 13, Color("efce8b"))
	close_button = _button(content, "Close", Rect2(364, 7, 50, 17), close)
	save_tab = _button(content, "SAVE", Rect2(12, 29, 64, 20), func(): _mode("save"))
	load_tab = _button(content, "LOAD", Rect2(80, 29, 64, 20), func(): _mode("load"))
	previous_page = _button(content, "<", Rect2(307, 29, 22, 20), func(): _page(-1))
	page_label = _label(content, "1 / 1", Rect2(334, 33, 53, 13), 9)
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next_page = _button(content, ">", Rect2(392, 29, 22, 20), func(): _page(1))
	cards = Control.new()
	content.add_child(cards)
	status = _label(content, "", Rect2(12, 204, 402, 24), 9, Color("b5d9d0"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(content, "Arrows / D-pad: choose   Enter / A: confirm   Esc / B: back", Rect2(12, 229, 402, 10), 8)
	confirmation = Panel.new()
	confirmation.position = Vector2(38, 65)
	confirmation.size = Vector2(350, 114)
	confirmation.add_theme_stylebox_override("panel", _style(Color("172b38"), Color("e6c98a"), 2))
	content.add_child(confirmation)
	confirm_text = _label(confirmation, "", Rect2(14, 12, 322, 60), 11)
	confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_yes = _button(confirmation, "Confirm", Rect2(169, 80, 90, 22), _confirm)
	confirm_no = _button(confirmation, "Cancel", Rect2(68, 80, 90, 22), _cancel_confirm)
	confirmation.hide()
	screen.hide()
	get_viewport().size_changed.connect(_fit)
	_fit()

func open(player: Node, description: String, only_load: bool) -> void:
	actor = player
	chapter = description
	load_only = only_load
	mode = "load" if only_load else "save"
	page = 0
	previous_lock = service.director.player_locked
	previous_pause = get_tree().paused
	service.director.player_locked = true
	if is_instance_valid(actor):
		actor.prepare_save_menu()
	get_tree().paused = true
	is_open = true
	heading.text = service.profile.menu_title
	save_tab.visible = not load_only
	confirmation.hide()
	screen.show()
	_fit()
	_refresh()

func close() -> void:
	if not is_open: return
	is_open = false
	screen.hide()
	get_tree().paused = previous_pause
	service.director.player_locked = previous_lock
	actor = null

func _fit() -> void:
	var extent := get_viewport().get_visible_rect().size
	var factor := minf(extent.x / 426.0, extent.y / 240.0)
	content.scale = Vector2.ONE * factor
	content.position = (extent - Vector2(426, 240) * factor) * 0.5

func _unhandled_input(event: InputEvent) -> void:
	if not is_open or event.is_echo(): return
	if event.is_action_pressed("ui_cancel"):
		if confirmation.visible: _cancel_confirm()
		else: close()
		get_viewport().set_input_as_handled()

func _mode(next: String) -> void:
	mode = next
	_refresh()
func _page(direction: int) -> void:
	page = clampi(page + direction, 0, ceili(service.profile.slot_count / 3.0) - 1)
	_refresh()

func _refresh() -> void:
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	slot_buttons.clear()
	var pages := ceili(service.profile.slot_count / 3.0)
	previous_page.disabled = page == 0
	next_page.disabled = page >= pages - 1
	page_label.text = "%d / %d" % [page + 1, pages]
	save_tab.disabled = mode == "save"
	load_tab.disabled = mode == "load"
	status.text = "Choose a slot to save your journey." if mode == "save" else "Choose a memory to continue. Loading replaces unsaved progress."
	for index in 3:
		var slot := page * 3 + index + 1
		if slot > service.profile.slot_count: break
		var info: Dictionary = service.inspect_slot(slot)
		var card := _button(cards, "", Rect2(12, 55 + index * 49, 402, 46), func(): choose_slot(slot))
		card.disabled = mode == "load" and info.status != "ready"
		card.set_meta("slot", slot)
		slot_buttons.append(card)
		_label(card, "%02d" % slot, Rect2(7, 11, 30, 25), 18, Color("e6c98a"))
		if info.status == "empty":
			_label(card, "Empty memory", Rect2(45, 8, 335, 15), 11)
			_label(card, "Select to save here" if mode == "save" else "No saved journey", Rect2(45, 25, 335, 12), 9, Color("8ca3ae"))
		elif info.status != "ready":
			_label(card, "Unavailable save", Rect2(45, 6, 335, 15), 11, Color("efb39d"))
			_label(card, info.error, Rect2(45, 24, 345, 15), 8)
		else: _summary(card, info.data, info.backup)
	_focus_slot()

func _summary(card: Button, data: Dictionary, backup: bool) -> void:
	var title: String = data.chapter if not data.chapter.is_empty() else "A remembered journey"
	_label(card, title, Rect2(45, 3, 343, 14), 10, Color("efce8b"))
	var minutes := int(data.play_seconds) / 60
	var date := Time.get_datetime_string_from_unix_time(int(data.saved_at)).replace("T", " ").left(16)
	_label(card, "%s  •  %02d:%02d  •  %s UTC%s" % [data.room_title.get_slice(" / ", 0), minutes / 60, minutes % 60, date, "  BACKUP" if backup else ""], Rect2(45, 16, 348, 10), 8, Color("a6bac6"))
	var health := ProgressBar.new()
	health.position = Vector2(45, 30)
	health.add_theme_font_size_override("font_size", 5)
	health.max_value = data.health.maximum
	health.value = data.health.current
	health.show_percentage = false
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health.add_theme_stylebox_override("background", _style(Color("101b26"), Color("687e86")))
	health.add_theme_stylebox_override("fill", _style(Color("78bfa1"), Color("78bfa1")))
	health.size = Vector2(54, 7)
	card.add_child(health)
	health.set_deferred("size", Vector2(54, 7))
	_label(card, "HP %d/%d" % [data.health.current, data.health.maximum], Rect2(104, 28, 65, 12), 9)
	_label(card, "%s %d" % [service.profile.currency_title, data.inventory.get(str(service.profile.currency_id), 0)], Rect2(172, 28, 88, 12), 9, Color("efce8b"))
	var names: Array[String] = []
	var keys: Array[PSXItem] = []
	for id in data.inventory:
		if data.inventory[id] <= 0 or not ResourceLoader.exists(data.catalog[id]): continue
		var item = load(data.catalog[id])
		if item is PSXItem and item.category == PSXItem.Category.KEY_ITEM:
			keys.append(item)
			names.append(item.display_name)
	card.tooltip_text = title + "\n" + data.room_title + "\nKey items: " + (", ".join(names) if not names.is_empty() else "None")
	if keys.is_empty(): _label(card, "Keys: —", Rect2(270, 28, 120, 12), 9)
	elif keys.size() == 1:
		_icon(card, keys[0].icon, Vector2(268, 27))
		_label(card, keys[0].display_name, Rect2(284, 28, 106, 12), 8)
	else:
		_label(card, "Keys", Rect2(266, 28, 26, 12), 8)
		for index in mini(4, keys.size()): _icon(card, keys[index].icon, Vector2(293 + index * 17, 27))
		if keys.size() > 4: _label(card, "+%d" % (keys.size() - 4), Rect2(363, 28, 29, 12), 8)

func choose_slot(slot: int) -> void:
	if confirmation.visible or not is_open: return
	var info: Dictionary = service.inspect_slot(slot)
	if mode == "load" and info.status != "ready": return
	pending_slot = slot
	if mode == "save" and info.status == "empty":
		_save(false)
		return
	confirm_text.text = ("Overwrite memory %02d?\nThe current journey will replace this slot." if mode == "save" else "Load memory %02d?\nUnsaved progress will be replaced.") % slot
	# Disable underlying controls so keyboard/gamepad focus stays in this dialog.
	_set_background_focus(false)
	confirmation.show()
	confirm_no.grab_focus()
	confirm_no.focus_neighbor_left = confirm_yes.get_path()
	confirm_no.focus_neighbor_right = confirm_yes.get_path()
	confirm_yes.focus_neighbor_left = confirm_no.get_path()
	confirm_yes.focus_neighbor_right = confirm_no.get_path()
	for button in [confirm_yes, confirm_no]:
		button.focus_neighbor_top = button.get_path()
		button.focus_neighbor_bottom = button.get_path()

func _confirm() -> void:
	confirmation.hide()
	_set_background_focus(true)
	if mode == "save": _save(true)
	else: _load()

func _cancel_confirm() -> void:
	confirmation.hide()
	_set_background_focus(true)
	_focus_slot()

func _set_background_focus(enabled: bool) -> void:
	for button in content.find_children("*", "Button", true, false):
		if confirmation.is_ancestor_of(button): continue
		button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE

func _save(overwrite: bool) -> void:
	var result: Dictionary = service.save_slot(pending_slot, actor, chapter, overwrite)
	_refresh()
	status.text = "Saved to memory %02d." % pending_slot if result.ok else result.error

func _load() -> void:
	var slot := pending_slot
	close()
	var result: Dictionary = await service.load_slot(slot)
	if not result.ok:
		open(null, "", true)
		status.text = result.error

func _focus_slot() -> void:
	for button in slot_buttons:
		if not button.disabled:
			button.grab_focus()
			return
	close_button.grab_focus()

static func _style(fill: Color, border: Color, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	return style
static func _install_gamepad_navigation() -> void:
	# Some Godot projects provide only keyboard ui_* defaults. Keep authored
	# gamepad mappings; supply the usual positional buttons when none exist.
	var buttons := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B,
		"ui_left": JOY_BUTTON_DPAD_LEFT, "ui_right": JOY_BUTTON_DPAD_RIGHT,
		"ui_up": JOY_BUTTON_DPAD_UP, "ui_down": JOY_BUTTON_DPAD_DOWN}
	for action in buttons:
		if not InputMap.has_action(action): InputMap.add_action(action)
		var has_button := false
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton: has_button = true
		if not has_button:
			var event := InputEventJoypadButton.new()
			event.button_index = buttons[action]
			InputMap.action_add_event(action, event)
static func _button(parent: Node, text: String, rect: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.add_theme_font_size_override("font_size", 10)
	button.add_theme_stylebox_override("normal", _style(Color("20333e"), Color("72857d")))
	button.add_theme_stylebox_override("hover", _style(Color("2c4650"), Color("e6c98a")))
	button.add_theme_stylebox_override("disabled", _style(Color("152630"), Color("425a62")))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, Color("fce5a5"), 2))
	button.add_theme_stylebox_override("pressed", _style(Color("36565e"), Color("e6c98a")))
	button.size = rect.size
	button.pressed.connect(action)
	parent.add_child(button)
	button.set_deferred("size", rect.size)
	return button
static func _label(parent: Node, text: String, rect: Rect2, pixels: int, color := Color("dde4db")) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.clip_text = true
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_constant_override("line_spacing", 0)
	label.add_theme_color_override("font_color", color)
	label.size = rect.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.set_deferred("size", rect.size)
	return label
static func _icon(parent: Node, texture: Texture2D, position: Vector2) -> void:
	if texture == null: return
	var icon := TextureRect.new()
	icon.texture = texture
	icon.position = position
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = Vector2(15, 15)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	icon.set_deferred("size", Vector2(15, 15))
