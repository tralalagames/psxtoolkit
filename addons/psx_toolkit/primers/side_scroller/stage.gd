@tool
extends Node2D
@export var world: PSXStageWorld
@export var stage_id: StringName
@export var title := "Stage"
@export var stage_width := 1280.0
@export var background := Color("213c50")
var hero: PSXSidePlayer
var hud: Label
var hint: Label
var camera: Camera2D
var map_panel: Panel
var mini: Control
var map_view: Control
var map_close: Button
var notice := ""
var notice_left := 0.0
func _enter_tree() -> void:
	if not Engine.is_editor_hint() and world != null: get_node("/root/PSX").saves.select_game(world.save_profile)
func _ready() -> void:
	if Engine.is_editor_hint(): queue_redraw(); return
	hero = get_node("Player")
	var psx := get_node("/root/PSX")
	world.select(stage_id, psx)
	psx.set_flag(world.flag(stage_id, "visited"), true)
	psx.saves.restore_room()
	camera = get_node("Camera")
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var top := ColorRect.new()
	top.size = Vector2(426, 26)
	top.color = Color("102331")
	layer.add_child(top)
	hud = Label.new()
	hud.position = Vector2(8, 3)
	hud.add_theme_font_size_override("font_size", 10)
	layer.add_child(hud)
	hint = Label.new()
	hint.position = Vector2(8, 224)
	hint.add_theme_font_size_override("font_size", 8)
	layer.add_child(hint)
	hero.message.connect(func(text): notice = text; notice_left = 3.0)
	mini = preload("res://addons/psx_toolkit/primers/side_scroller/minimap.gd").new()
	mini.room = self
	mini.position = Vector2(326, 30)
	mini.size = Vector2(92, 46)
	mini.visible = hero.preset.show_minimap and not world.exploration
	layer.add_child(mini)
	map_panel = Panel.new()
	map_panel.position = Vector2.ZERO
	map_panel.size = Vector2(426, 240)
	var style := StyleBoxFlat.new(); style.bg_color = Color("10162b"); map_panel.add_theme_stylebox_override("panel", style)
	layer.add_child(map_panel)
	map_view = preload("res://addons/psx_toolkit/primers/side_scroller/minimap.gd").new()
	map_view.room = self
	map_view.position = Vector2(8, 25)
	map_view.size = Vector2(410, 172)
	map_panel.add_child(map_view)
	var close := Button.new()
	map_close = close
	close.text = "Close (M / Back)" if world.exploration else "Close (M / Start)"
	close.add_theme_font_size_override("font_size", 10)
	close.position = Vector2(12, 208)
	close.pressed.connect(_toggle_map)
	map_panel.add_child(close)
	var legend := Label.new(); legend.text = world.title + "  /  Gold: you   Rose: save room"; legend.position = Vector2(10, 5); legend.add_theme_font_size_override("font_size", 10); map_panel.add_child(legend)
	if not world.exploration:
		var leave := Button.new()
		leave.text = "Return to stage map"
		leave.add_theme_font_size_override("font_size", 10)
		leave.position = Vector2(205, 208)
		leave.pressed.connect(func(): _toggle_map(); psx.stages.return_to_map(world))
		map_panel.add_child(leave)
	map_panel.hide()
	if hero.preset.show_inventory:
		var bag := preload("res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd").new()
		bag.actor = hero
		bag.toggle_action = &"pf_inventory"
		add_child(bag)
func _unhandled_input(event: InputEvent) -> void:
	if not Engine.is_editor_hint() and event.is_action_pressed("pf_map") and not event.is_echo():
		_toggle_map()
		get_viewport().set_input_as_handled()
func _toggle_map() -> void:
	var psx := get_node("/root/PSX")
	if map_panel.visible:
		map_panel.hide()
		psx.player_locked = false
		hero.release_required = true
	elif not psx.player_locked and not psx.transitions.busy:
		psx.player_locked = true
		hero.prepare_save_menu()
		map_panel.show()
		map_close.grab_focus()
func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	camera.position = Vector2(clampf(hero.position.x, 213, stage_width - 213), 120)
	hud.text = "%s   HP %d/%d   COINS %d" % [title.to_upper(), hero.health.current, hero.health.maximum, hero.inventory.count(&"trail_coins")]
	notice_left = maxf(0, notice_left - delta)
	hint.text = notice if notice_left > 0 else ("Space/A: jump  J/X: attack  M/Back: map  Tab/Start: inventory" if world.exploration else "Space/A: jump  Shift/RT: run  J/X: attack  I/Y: ability  M/Start: map")
func _draw() -> void:
	draw_rect(Rect2(0, 0, stage_width, 360), background)
	for x in range(-30, int(stage_width), 110):
		draw_colored_polygon(PackedVector2Array([Vector2(x, 210), Vector2(x + 70, 55), Vector2(x + 160, 210)]), background.lightened(0.06))
		draw_rect(Rect2(x + 12, 112, 5, 98), background.lightened(0.1))
