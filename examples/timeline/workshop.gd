extends Control
const FOLDERS = ["adventure", "platformer", "run_and_gun", "metroidvania", "platformer_3d", "rpg_2d", "rpg_3d", "survival_horror", "action_3d", "fps", "shmup", "brawler", "dungeon", "tactics", "rail_shooter_2d", "rail_shooter_3d", "rhythm"]
func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("171e2b")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_label("PSX TOOLKIT", Vector2(12, 8), 19, Color("e1c78c"))
	_label("PLAYABLE PRIMERS / SCROLL", Vector2(12, 39), 10)
	_label("CUTSCENE WORKSHOP", Vector2(220, 39), 10)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 59)
	scroll.size = Vector2(200, 155)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var first := _button("Play 2D action-adventure primer", Rect2(12, 59, 194, 20), func():
		get_node("/root/PSX").saves.select_game(load("res://examples/adventure/save_profile.tres"))
		get_node("/root/PSX").enter_adventure_room("res://examples/adventure/courtyard.tscn")
	)
	first.reparent(list)
	first.custom_minimum_size = Vector2(180, 20)
	_compact(first)
	for index in 4:
		var folder: String = FOLDERS[index + 1]
		var button := _button(["Play Platformer", "Play Run and Gun", "Play Metroidvania", "Play 3D Platformer"][index], Rect2(12, 91 + index * 32, 194, 20), func():
			var world := load("res://examples/" + folder + "/world.tres") as PSXStageWorld
			get_node("/root/PSX").stages.enter(world, world.start)
		)
		button.reparent(list)
		button.custom_minimum_size = Vector2(180, 20)
		_compact(button)
	for dimension in ["2d", "3d"]:
		var button := _button("Play " + dimension.to_upper() + " Turn-Based RPG", Rect2(0, 0, 194, 20), func():
			get_node("/root/PSX").rpg.enter(load("res://examples/rpg_" + dimension + "/rpg_profile.tres"))
		)
		button.reparent(list)
		button.custom_minimum_size = Vector2(180, 20)
		_compact(button)
	for row in [["Survival Horror", "survival_horror", "entrance"], ["3D Action-Adventure", "action_3d", "plaza"], ["First-Person Shooter", "fps", "outpost"], ["Shoot 'em Up", "shmup", "channel"], ["Beat 'em Up", "brawler", "docks"], ["Dungeon Crawler", "dungeon", "vestibule"], ["3D Tactical RPG", "tactics", "crossing"], ["2D Rail Shooter", "rail_shooter_2d", "route"], ["3D Rail Shooter", "rail_shooter_3d", "route"], ["Rhythm Game", "rhythm", "pulse"]]:
		var button := _button("Play " + row[0], Rect2(0, 0, 194, 20), func():
			get_node("/root/PSX").saves.select_game(load("res://examples/" + row[1] + "/save_profile.tres"))
			get_node("/root/PSX").enter_adventure_room("res://examples/" + row[1] + "/" + row[2] + ".tscn")
		)
		button.reparent(list); button.custom_minimum_size = Vector2(180, 20); _compact(button)
	for index in 3:
		var file: String = ["four_rooms", "two_rooms_2d", "two_rooms_3d"][index]
		_button(["Play all four rooms", "Play the two 2D rooms", "Play the two 3D rooms"][index], Rect2(220, 59 + index * 32, 194, 27), func():
			get_node("/root/PSX").play(load("res://examples/timeline/" + file + ".tres"))
		)
	var game := OptionButton.new()
	game.position = Vector2(220, 158)
	game.add_theme_font_size_override("font_size", 10)
	for title in ["Adventure saves", "Platformer saves", "Run and Gun saves", "Metroidvania saves", "3D Platformer saves", "2D RPG saves", "3D RPG saves", "Survival Horror saves", "3D Action-Adventure saves", "FPS saves", "Shoot 'em Up saves", "Beat 'em Up saves", "Dungeon saves", "Tactics saves", "2D Rail saves", "3D Rail saves", "Rhythm saves"]: game.add_item(title)
	add_child(game)
	game.set_deferred("size", Vector2(194, 23))
	_button("Load saved game", Rect2(220, 188, 194, 25), func():
		get_node("/root/PSX").saves.select_game(load("res://examples/" + FOLDERS[game.selected] + "/save_profile.tres"))
		get_node("/root/PSX").saves.open_menu(null, "", true)
	)
	_label("426 x 240  /  Editable worlds, controls, combat and inventory", Vector2(12, 224), 9, Color("9fadb9"))
	first.grab_focus()
func _button(text: String, rect: Rect2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.add_theme_font_size_override("font_size", 10)
	button.pressed.connect(callback)
	add_child(button)
	button.set_deferred("size", rect.size)
	return button
func _label(text: String, position: Vector2, pixels: int, tint := Color.WHITE) -> void:
	var label := Label.new()
	label.text = text
	label.position = position
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	add_child(label)
func _compact(button: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("263747") if state == "hover" else Color("111d2b")
		style.content_margin_left = 4
		style.content_margin_right = 4
		style.content_margin_top = 1
		style.content_margin_bottom = 1
		if state == "focus":
			style.bg_color = Color.TRANSPARENT
			style.border_color = Color("e1c78c")
			style.set_border_width_all(1)
		button.add_theme_stylebox_override(state, style)

