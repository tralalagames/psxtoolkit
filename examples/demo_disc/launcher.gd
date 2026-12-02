extends Control

const CATALOG = preload("res://examples/demo_disc/catalog.gd")
const SESSION = preload("res://examples/demo_disc/session.gd")
const PAPER := Color("f5ecd8")
const MINT := Color("9ce7cd")
const MUTED := Color("a1b8ba")
const INK := Color("101c26")
const SHELF_SIZE := 6
const TILE_STEP := 61
var ids := CATALOG.entries()
var session: Node
var cover: TextureRect
var genre: Label
var title_label: Label
var detail: Label
var counter: Label
var shelf: Array[Button] = []
var start_index := 0
var stick_direction := 0
var bold := FontVariation.new()

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	session = get_node_or_null("/root/DiscSession")
	if session == null:
		session = SESSION.new()
		session.name = "DiscSession"
		# The root may still be adding its main scene.
		get_tree().root.add_child.call_deferred(session)
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.6
	_label("Demo Disc", Rect2(39,1,155,28),21,PAPER,true)
	_label("PSX TOOLKIT", Rect2(246,7,83,19),10,MUTED,true)
	counter = _label("",Rect2(343,7,69,19),11,MINT,true)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cover = _picture(self,Rect2(12,42,206,116))
	genre = _label("",Rect2(231,40,185,25),9,MINT,true)
	title_label = _label("",Rect2(230,65,187,31),19,PAPER,true)
	detail = _label("",Rect2(231,95,180,43),10,PAPER)
	detail.add_theme_constant_override("line_spacing",-2)
	detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var play := _button("Play demo   ▶",Rect2(231,142,94,20),launch_selected)
	play.add_theme_color_override("font_color",INK)
	play.add_theme_color_override("font_hover_color",INK)
	play.add_theme_color_override("font_pressed_color",INK)
	play.add_theme_stylebox_override("normal",_style(MINT,MINT))
	play.add_theme_stylebox_override("hover",_style(PAPER,PAPER))
	play.add_theme_stylebox_override("pressed",_style(Color("7cc4b1"),MINT))
	play.size = Vector2(98,20)
	_button("‹",Rect2(5,180,17,34),func(): move_selection(-1))
	for i in SHELF_SIZE:
		var tile := _button("",Rect2(26+i*TILE_STEP,177,59,38),func(): select(start_index+i))
		_picture(tile,Rect2(2,2,55,32))
		shelf.append(tile)
	_button("›",Rect2(398,180,21,34),func(): move_selection(1))
	_label("← →  Browse     Enter / A  Play",Rect2(12,221,201,17),9,MUTED)
	var hint := _label("F1 / hold Start  •  Return to disc",Rect2(201,221,213,17),9,MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	select(session.selected)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	# Concentric grooves frame the title like the printed face of a disc.
	var hub := Vector2(21,16)
	draw_circle(hub,11,MINT)
	for radius: float in [8.5,7,5]:
		draw_arc(hub,radius,0,TAU,32,Color("569b96"),0.75)
	draw_circle(hub,3.0,INK)
	draw_line(Vector2(12,31),Vector2(414,31),Color("506164"),1)
	draw_rect(Rect2(10,40,210,120),Color("546568"))
	draw_rect(Rect2(0,170,426,49),Color("1c2c36"))
	draw_line(Vector2(0,170),Vector2(426,170),Color("36474e"),1)
	draw_line(Vector2(12,31),Vector2(81,31),MINT,2)

func _label(caption: String, rect: Rect2, pixels: int, tint: Color, heavy := false) -> Label:
	var node := Label.new()
	node.position = rect.position
	node.size = rect.size
	node.text = caption
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size",pixels)
	node.add_theme_color_override("font_color",tint)
	if heavy: node.add_theme_font_override("font",bold)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	return node

func _picture(parent: Control, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.position = rect.position
	node.size = rect.size
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _style(fill: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.content_margin_left = 0
	style.content_margin_right = 0
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	return style

func _button(caption: String, rect: Rect2, callback: Callable) -> Button:
	var node := Button.new()
	node.text = caption
	node.position = rect.position
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_font_size_override("font_size",11)
	node.add_theme_stylebox_override("normal",_style(Color("293d47"),Color("486065")))
	node.add_theme_stylebox_override("hover",_style(Color("40565c"),PAPER))
	node.add_theme_stylebox_override("pressed",_style(INK,MINT))
	node.size = rect.size
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.pressed.connect(callback)
	add_child(node)
	return node

func move_selection(step: int) -> void:
	select(posmod(session.selected + step,ids.size()))

func select(index: int) -> void:
	if index < 0 or index >= ids.size(): return
	session.selected = index
	var id := ids[index]
	var notes: Array = CATALOG.NOTES[id]
	cover.texture = CATALOG.artwork(id)
	title_label.text = notes[0]
	genre.text = CATALOG.genre_title(id).to_upper()
	genre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.text = notes[1]
	counter.text = "%02d   /   %02d" % [index+1, ids.size()]
	start_index = clampi(index - 2,0,maxi(0,ids.size()-SHELF_SIZE))
	for i in shelf.size():
		var entry := ids[start_index+i]
		var tile := shelf[i]
		var selected := start_index+i == index
		var image := tile.get_child(0) as TextureRect
		image.texture = CATALOG.artwork(entry)
		image.modulate = Color.WHITE if selected else Color("b0bfbe")
		tile.add_theme_stylebox_override("normal",_style(MINT if selected else Color("24333a"),MINT if selected else Color("4c6064"),2))
		tile.tooltip_text = "%s · %s" % [CATALOG.NOTES[entry][0],CATALOG.genre_title(entry)]

func launch_selected() -> void:
	if not session.is_inside_tree(): return
	var error: Error = session.play(ids[session.selected])
	if error != OK and error != ERR_BUSY: detail.text = "Could not load this demo. " + error_string(error)

func _input(event: InputEvent) -> void:
	var step := 0
	var launch := false
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT, KEY_A: step = -1
			KEY_RIGHT, KEY_D: step = 1
			KEY_PAGEUP: step = -SHELF_SIZE
			KEY_PAGEDOWN: step = SHELF_SIZE
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: launch = not event.echo
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT: step = -1
			JOY_BUTTON_DPAD_RIGHT: step = 1
			JOY_BUTTON_LEFT_SHOULDER: step = -SHELF_SIZE
			JOY_BUTTON_RIGHT_SHOULDER: step = SHELF_SIZE
			JOY_BUTTON_A: launch = true
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
		if absf(event.axis_value) < 0.35: stick_direction = 0
		elif absf(event.axis_value) >= 0.65 and signi(roundi(event.axis_value)) != stick_direction:
			stick_direction = signi(roundi(event.axis_value))
			step = stick_direction
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: step = -1
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: step = 1
	if step != 0 or launch:
		get_viewport().set_input_as_handled()
		if launch: launch_selected()
		else: move_selection(step)
