extends CanvasLayer
var stage: Node
var status: Label
var hint: Label
var panel: PanelContainer
var content: VBoxContainer
var paused := false
func _ready() -> void:
	stage = get_parent(); layer = 40
	status = label(Vector2(7,5),10); hint = label(Vector2(7,226),8)
	panel = PanelContainer.new(); panel.position = Vector2(102,48); panel.size = Vector2(222,140); add_child(panel); content = VBoxContainer.new(); panel.add_child(content)
	show_ready()
func label(at: Vector2, font_size: int) -> Label:
	var result := Label.new(); result.position = at; result.add_theme_font_size_override("font_size",font_size); result.add_theme_color_override("font_shadow_color",Color.BLACK); result.add_theme_constant_override("shadow_offset_x",1); result.add_theme_constant_override("shadow_offset_y",1); add_child(result); return result
func _process(_delta: float) -> void: status.text = stage.status_text(); hint.text = stage.hint_text()
func clear(title: String) -> void:
	for child in content.get_children(): content.remove_child(child); child.queue_free()
	var title_label := Label.new(); title_label.text = title; title_label.add_theme_font_size_override("font_size",12); content.add_child(title_label); panel.show()
func button(text: String, action: Callable, focus := false) -> void:
	var result := Button.new(); result.text = text; result.add_theme_font_size_override("font_size",10); result.pressed.connect(action); content.add_child(result)
	if focus: result.grab_focus()
func start() -> void:
	if stage.begin(): panel.hide()
func show_ready() -> void:
	clear("READY / " + stage.title)
	button("Start",start,true); button("Save checkpoint",func(): get_node("/root/PSX").saves.open_menu(stage.hero,stage.title)); load_button(); menu_button()
func show_result(won: bool) -> void:
	clear(("STAGE CLEAR" if won else "TRY AGAIN") + " / %d" % stage.score)
	button("Replay",stage.retry,true)
	if won:
		button("Save progress",func(): get_node("/root/PSX").saves.open_menu(stage.hero,stage.title))
		if not stage.next_scene.is_empty(): button("Continue",func(): get_node("/root/PSX").enter_adventure_room(stage.next_scene,stage.profile.transition))
	load_button(); menu_button()
func load_button() -> void: button("Load",func(): get_node("/root/PSX").saves.open_menu(null,"",true))
func menu_button() -> void:
	if not stage.profile.menu_scene.is_empty(): button("Workshop",func(): get_node("/root/PSX").player_locked = false; get_tree().change_scene_to_file(stage.profile.menu_scene))
func toggle_pause() -> void:
	var psx := get_node("/root/PSX")
	if paused:
		paused = false; psx.player_locked = false
		if stage.finished: show_result(stage.won)
		elif not stage.started: show_ready()
		else: panel.hide()
		return
	if psx.player_locked: return
	paused = true; psx.player_locked = true; clear("PAUSED"); button("Resume",toggle_pause,true); load_button(); menu_button()
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("sx_pause") and not event.is_echo(): toggle_pause(); get_viewport().set_input_as_handled()
