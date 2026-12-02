extends CanvasLayer
var actor: PSXHorrorPlayer
var status: Label
var prompt: Label
var notice: Label
var reticle: Control
var panel: Panel
var content: VBoxContainer
var notice_time := 0.0
var storage_open := false
func _ready() -> void:
	layer = 30
	status = _label(Vector2(8, 5), 10)
	prompt = _label(Vector2(8, 220), 9)
	notice = _label(Vector2(8, 202), 9)
	actor.message.connect(func(text: String): notice.text = text; notice_time = 4)
	reticle = Control.new(); reticle.position = Vector2(213, 120); add_child(reticle)
	for rect in [Rect2(-8, -1, 5, 2), Rect2(3, -1, 5, 2), Rect2(-1, -8, 2, 5), Rect2(-1, 3, 2, 5)]:
		var line := ColorRect.new(); line.position = rect.position; line.size = rect.size; line.color = Color("f5e6c8"); line.mouse_filter = Control.MOUSE_FILTER_IGNORE; reticle.add_child(line)
	panel = Panel.new(); panel.position = Vector2(32, 18); panel.size = Vector2(362, 202)
	var style := StyleBoxFlat.new(); style.bg_color = Color("182325"); style.border_color = Color("b7a77c"); style.set_border_width_all(1); panel.add_theme_stylebox_override("panel", style); add_child(panel)
	var scroll := ScrollContainer.new(); scroll.position = Vector2(8, 7); scroll.size = Vector2(346, 188); scroll.follow_focus = true; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; panel.add_child(scroll)
	content = VBoxContainer.new(); content.size_flags_horizontal = Control.SIZE_EXPAND_FILL; scroll.add_child(content)
	panel.hide()
func _label(at: Vector2, pixels: int) -> Label:
	var label := Label.new(); label.position = at; label.add_theme_font_size_override("font_size", pixels); label.add_theme_color_override("font_shadow_color", Color.BLACK); label.add_theme_constant_override("shadow_offset_x", 1); label.add_theme_constant_override("shadow_offset_y", 1); add_child(label); return label
func _process(delta: float) -> void:
	var gun := actor.combat.weapon()
	var ammo := "--" if gun == null else ("unlimited" if gun.ammunition == &"" else str(actor.inventory.count(gun.ammunition)))
	status.text = "HP %d/%d   AMMO %s   BAG %d/%d   %s" % [actor.health.current, actor.health.maximum, ammo, actor.inventory.used_slots(), actor.profile.inventory_capacity, "SHOULDER" if actor.combat_view == 1 else "FIXED"]
	var nearby := actor.nearest()
	prompt.text = "E/A: " + nearby.caption if nearby != null and not actor.aiming else "L2/Q/RMB: aim  R2/J/LMB: fire  V/Y: view  Tab: bag"
	notice_time -= delta
	if notice_time <= 0: notice.text = ""
	reticle.visible = actor.aiming and actor.combat_view == 1 and not get_node("/root/PSX").player_locked
func _clear() -> void:
	for child in content.get_children(): content.remove_child(child); child.queue_free()
func _title(text: String) -> void:
	var label := Label.new(); label.text = text; label.add_theme_font_size_override("font_size", 11); content.add_child(label)
func _button(text: String, callback: Callable) -> Button:
	var button := Button.new(); button.text = text; button.add_theme_font_size_override("font_size", 10); button.pressed.connect(callback); content.add_child(button); return button
func open_storage() -> void:
	actor.prepare_save_menu()
	get_node("/root/PSX").player_locked = true
	storage_open = true; panel.show(); _storage()
func _storage() -> void:
	_clear(); _title("ITEM BOX / Bag %d of %d" % [actor.inventory.used_slots(), actor.profile.inventory_capacity])
	var close := _button("Close", close_storage)
	for id in actor.inventory.catalog():
		var item: PSXItem = actor.inventory.catalog()[id]
		var count: int = actor.inventory.count(id)
		if count > 0: _button("Store %s x%d" % [item.display_name, count], func(): actor.inventory.deposit(id); _storage())
		var stored := int(actor.inventory.storage().get(str(id), 0))
		if stored > 0: _button("Take %s x%d" % [item.display_name, stored], func():
			if not actor.inventory.withdraw(id): actor.message.emit("Bag or stack full.")
			_storage()
		)
	close.grab_focus()
func close_storage() -> void:
	storage_open = false; panel.hide(); get_node("/root/PSX").player_locked = false; actor.release_required = true
func show_defeat() -> void:
	actor.set_aiming(false)
	panel.show(); _clear(); _title("YOU FELL / Load a previous memory")
	_button("Load saved game", func(): get_node("/root/PSX").saves.open_menu(null, "", true)).grab_focus()
	if not actor.profile.menu_scene.is_empty(): _button(actor.profile.menu_caption, func(): get_tree().change_scene_to_file(actor.profile.menu_scene))
func _unhandled_input(event: InputEvent) -> void:
	if storage_open and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("sh_inventory")):
		close_storage(); get_viewport().set_input_as_handled()
