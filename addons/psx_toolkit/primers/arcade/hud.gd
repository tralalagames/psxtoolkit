extends CanvasLayer
var actor: PSXArcadePlayer
var status: Label
var hint: Label
var notice: Label
var panel: PanelContainer
var content: VBoxContainer
var paused := false
var notice_left := 0.0
func _ready() -> void:
	layer = 30
	status = label(Vector2(8, 5)); hint = label(Vector2(8, 224)); notice = label(Vector2(8, 210))
	actor.message.connect(func(text): notice.text = text; notice_left = 3)
	panel = PanelContainer.new(); panel.position = Vector2(85, 40); panel.size = Vector2(256, 160); add_child(panel)
	content = VBoxContainer.new(); panel.add_child(content); panel.hide()
func label(at: Vector2) -> Label:
	var node := Label.new(); node.position = at; node.add_theme_font_size_override("font_size", 9); node.add_theme_color_override("font_shadow_color", Color.BLACK); node.add_theme_constant_override("shadow_offset_x", 1); node.add_theme_constant_override("shadow_offset_y", 1); add_child(node); return node
func _process(delta: float) -> void:
	status.text = get_parent().hud_text(); hint.text = get_parent().hint_text()
	notice_left -= delta
	if notice_left <= 0: notice.text = ""
func clear(title: String) -> void:
	for node in content.get_children(): content.remove_child(node); node.queue_free()
	var text := Label.new(); text.text = title; text.add_theme_font_size_override("font_size", 12); content.add_child(text)
func button(text: String, callback: Callable) -> Button:
	var node := Button.new(); node.text = text; node.add_theme_font_size_override("font_size", 10); node.pressed.connect(callback); content.add_child(node); return node
func toggle_pause() -> void:
	var psx := get_node("/root/PSX")
	if paused:
		paused = false; panel.hide(); psx.player_locked = false; actor.release_required = true
		if get_parent().cleared: victory()
		return
	if psx.player_locked or actor.dead: return
	paused = true; actor.prepare_save_menu(); psx.player_locked = true; panel.show(); clear("PAUSED")
	button("Resume", toggle_pause).grab_focus()
	button("Load saved game", func(): psx.saves.open_menu(null, "", true))
	if not actor.profile.menu_scene.is_empty(): button("Return to workshop", func(): psx.player_locked = false; get_tree().change_scene_to_file(actor.profile.menu_scene))
func defeat() -> void:
	panel.show(); clear("DEFEATED")
	button("Retry stage", func(): get_parent().retry()).grab_focus()
	button("Load saved game", func(): get_node("/root/PSX").saves.open_menu(null, "", true))
func victory() -> void:
	panel.show(); clear("STAGE CLEAR")
	button("Save progress", func(): get_node("/root/PSX").saves.open_menu(actor, get_parent().title + ": cleared")).grab_focus()
	if not get_parent().next_scene.is_empty(): button("Continue", func(): get_node("/root/PSX").enter_adventure_room(get_parent().next_scene, actor.profile.transition))
	if not actor.profile.menu_scene.is_empty(): button("Return to workshop", func(): get_tree().change_scene_to_file(actor.profile.menu_scene))
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pf_pause") and not event.is_echo(): toggle_pause(); get_viewport().set_input_as_handled()
