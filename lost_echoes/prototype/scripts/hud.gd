extends CanvasLayer
var actor: Node
var panel: Control
var life: Label
var prompt: Label
var notice: Label
var help: Label
var notice_left := 0.0
var photo := false
var notice_back: ColorRect
func _ready() -> void:
	panel = Control.new(); panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); panel.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(panel)
	_back(Vector2.ZERO, Vector2(426, 23), 0.32)
	_back(Vector2(0, 220), Vector2(426, 20), 0.65)
	notice_back = _back(Vector2(26, 154), Vector2(374, 57), 0.88); notice_back.hide()
	life = _label(Vector2(10, 7), Vector2(140, 15), 10, Color("e0d6ae"))
	var title := _label(Vector2(270, 8), Vector2(146, 14), 9, Color("d9cfab")); title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; title.text = "L O S T  E C H O E S"
	prompt = _label(Vector2(50, 201), Vector2(326, 16), 9, Color("e8dbad")); prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help = _label(Vector2(8, 224), Vector2(410, 12), 8, Color("b7bdac")); help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.text = "WASD move  Shift dash  Space jump  J sword  E interact  I echo  Tab bag"
	notice = _label(Vector2(35, 160), Vector2(356, 42), 10, Color("fff0c9")); notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	actor.message.connect(show_message)
func _back(at: Vector2, size: Vector2, opacity: float) -> ColorRect:
	var color := ColorRect.new(); color.position = at; color.size = size; color.color = Color(0.035, 0.065, 0.055, opacity); color.mouse_filter = Control.MOUSE_FILTER_IGNORE; panel.add_child(color); return color
func _label(at: Vector2, size: Vector2, pixels: int, color: Color) -> Label:
	var label := Label.new(); label.position = at; label.size = size
	label.add_theme_font_size_override("font_size", pixels); label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("101d17")); label.add_theme_constant_override("shadow_offset_x", 1); label.add_theme_constant_override("shadow_offset_y", 1)
	panel.add_child(label); return label
func _process(delta: float) -> void:
	life.text = "LIFE  %d / %d" % [actor.health.current, actor.health.maximum]
	var target: Node = actor.nearest()
	prompt.text = "E / X  " + target.caption if target != null and not actor.paused else ""
	if notice_left > 0.0:
		notice_left -= delta
		if notice_left <= 0: notice.text = ""
	panel.visible = not photo and not get_node("/root/PSX").player_locked
	notice_back.visible = not notice.text.is_empty()
	prompt.visible = notice.text.is_empty()
func show_message(text: String) -> void:
	notice.text = text; notice_left = 7.0
func toggle_photo() -> void: photo = not photo
func toggle_pause() -> void:
	actor.paused = not actor.paused
	notice.text = "PAUSED\nEsc / Start to continue" if actor.paused else ""
	notice_left = 0.0
func show_defeat() -> void:
	notice.text = "THE ECHO FADES\nReturn to a saved memory."
