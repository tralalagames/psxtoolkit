extends CanvasLayer

var heading := Label.new()
var hint := Label.new()
var speaker := Label.new()
var words := Label.new()
var skip := Label.new()
var dialogue := ColorRect.new()
var field := Control.new()
var message_time := 0.0

func _ready() -> void:
	add_child(field)
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(field, heading, Vector2(18, 12), 16, Color("ecdfbe"))
	_label(field, hint, Vector2(18, 439), 16, Color.WHITE)
	add_child(dialogue)
	dialogue.position = Vector2(0, 375)
	dialogue.size = Vector2(852, 105)
	dialogue.color = Color("101719ed")
	dialogue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(dialogue, speaker, Vector2(27, 10), 15, Color("e9b87c"))
	_label(dialogue, words, Vector2(27, 37), 21, Color("f2f0e8"))
	_label(dialogue, skip, Vector2(694, 14), 13, Color("a5b8b7"))
	skip.text = "Enter / A   Skip"
	dialogue.hide()

func _label(parent: Node, label: Label, at: Vector2, pixels: int, color: Color) -> void:
	parent.add_child(label)
	label.position = at
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("172124"))
	label.add_theme_constant_override("outline_size", 4)

func notice(line: String) -> void:
	if line.is_empty(): return
	message_time = 3.0
	hint.text = line

func show_line(who: String, line: String) -> void:
	field.hide()
	dialogue.show()
	speaker.text = who
	words.text = line

func explore() -> void:
	dialogue.hide()
	field.show()

func _process(delta: float) -> void:
	var room := get_parent()
	if not field.visible: return
	heading.text = room.title.to_upper()
	message_time = maxf(0, message_time - delta)
	if message_time > 0: return
	var marker: Node = room.get_node("Player").nearest()
	hint.text = "E / A    " + marker.caption if marker else room.objective_text()
