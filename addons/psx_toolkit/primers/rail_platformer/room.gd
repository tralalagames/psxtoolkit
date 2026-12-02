extends Node3D
@export var world: PSXStageWorld
@export var map_mode := false
@export var stage_id: StringName
@export var title := "Cloudbound Isles"
var hero: PSXRailPlayer
var hud: Label
var hint: Label
var menu: Panel
var notice := ""
var notice_left := 0.0
func _enter_tree() -> void:
	if world != null: get_node("/root/PSX").saves.select_game(world.save_profile)
func _ready() -> void:
	hero = get_node("Player")
	var psx := get_node("/root/PSX")
	if map_mode: select_node(world.selected(psx))
	else:
		world.select(stage_id, psx)
		psx.set_flag(world.flag(stage_id, "visited"), true)
	hero.after_spawn()
	hero.message.connect(func(text): notice = text; notice_left = 3)
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var top := ColorRect.new()
	top.color = Color("152637")
	top.size = Vector2(426, 24)
	layer.add_child(top)
	hud = Label.new()
	hud.position = Vector2(8, 3)
	hud.add_theme_font_size_override("font_size", 10)
	layer.add_child(hud)
	var bottom := ColorRect.new()
	bottom.color = Color("152637")
	bottom.position = Vector2(0, 208)
	bottom.size = Vector2(426, 32)
	layer.add_child(bottom)
	hint = Label.new()
	hint.position = Vector2(8, 209)
	hint.add_theme_font_size_override("font_size", 9)
	hint.add_theme_constant_override("line_spacing", -2)
	layer.add_child(hint)
	menu = Panel.new()
	menu.position = Vector2(73, 65)
	menu.size = Vector2(280, 110)
	layer.add_child(menu)
	var close := Button.new()
	close.text = "Continue (M / Start)"
	close.position = Vector2(20, 18)
	close.add_theme_font_size_override("font_size", 12)
	close.pressed.connect(toggle_menu)
	menu.add_child(close)
	if not map_mode:
		var leave := Button.new()
		leave.text = "Return to world map"
		leave.position = Vector2(20, 62)
		leave.add_theme_font_size_override("font_size", 12)
		leave.pressed.connect(func(): toggle_menu(); psx.stages.return_to_map(world))
		menu.add_child(leave)
	menu.hide()
	if hero.preset.show_inventory:
		var inventory_ui := preload("res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd").new()
		inventory_ui.actor = hero
		inventory_ui.toggle_action = &"pf_inventory"
		add_child(inventory_ui)
func select_node(id: StringName) -> void:
	var entry := world.node(id)
	if entry == null: entry = world.node(world.start)
	if hero != null:
		hero.position = entry.position_3d + Vector3(0, 0.06, 2.4)
		hero.checkpoint = hero.position
		hero.after_spawn()
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pf_map") and not event.is_echo():
		toggle_menu()
		get_viewport().set_input_as_handled()
func toggle_menu() -> void:
	var psx := get_node("/root/PSX")
	if menu.visible:
		menu.hide()
		psx.player_locked = false
		hero.release_required = true
	elif not psx.player_locked and not psx.transitions.busy:
		psx.player_locked = true
		hero.prepare_save_menu()
		menu.show()
		menu.get_child(0).grab_focus()
func _process(delta: float) -> void:
	hud.text = "%s   HP %d/%d   COINS %d" % [title.to_upper(), hero.health.current, hero.health.maximum, hero.inventory.count(&"sky_coins")]
	notice_left = maxf(0, notice_left - delta)
	hint.text = "WASD / stick: explore  E/A: enter or save\nShift/RT: run  Tab/Select: inventory" if map_mode else "A/D or stick: move  Space/A: jump  Shift/RT: run\nTab/Select: inventory   M/Start: menu"
	var nearest: PSXRailMarker
	var best := 2.2
	for marker in get_tree().get_nodes_in_group("rail_marker"):
		if marker.kind in [PSXRailMarker.Kind.CHECKPOINT, PSXRailMarker.Kind.GOAL]: continue
		var distance: float = marker.global_position.distance_to(hero.global_position)
		if distance < best: best = distance; nearest = marker
	if nearest != null:
		hint.text = nearest.caption + ("   [E / A]" if map_mode else "   [E / Up]") if nearest.available() else nearest.caption + " — clear the previous stage"
		if map_mode: get_node("/root/PSX").set_flag(world.flag(nearest.node_id, "discovered"), true)
	if notice_left > 0: hint.text = notice
