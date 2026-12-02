extends Node2D
@export var profile: PSXBrawlerProfile
@export var title := "NEON DOCKS"
@export var stage_width := 1000.0
@export_file("*.tscn") var next_scene := ""
@export var stage_id: StringName = &"docks"
var hero: PSXBrawlerPlayer
var cleared := false
func _enter_tree() -> void: get_node("/root/PSX").saves.select_game(profile.save_profile)
func _ready() -> void:
	hero = $Player
	var hud := preload("res://addons/psx_toolkit/primers/arcade/hud.gd").new(); hud.name = "HUD"; hud.actor = hero; add_child(hud)
	if hero.inventory.show_inventory:
		var bag := preload("res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd").new(); bag.actor = hero; bag.toggle_action = &"pf_inventory"; add_child(bag)
	cleared = get_node("/root/PSX").get_flag(StringName("brawler:" + str(stage_id) + ":clear"))
	if cleared: hud.victory()
func active_arena() -> Node:
	for arena in get_children():
		if arena.get_script() == load("res://addons/psx_toolkit/primers/brawler/encounter.gd") and arena.active: return arena
	return null
func can_save() -> bool: return active_arena() == null
func interact() -> void:
	if hero.position.x < 110 and can_save(): get_node("/root/PSX").saves.open_menu(hero, title)
func _process(_delta: float) -> void:
	$Camera2D.position = Vector2(clampf(hero.position.x, 213, stage_width - 213), 120)
	if cleared or hero.dead: return
	for node in get_children():
		if node.get_script() == load("res://addons/psx_toolkit/primers/brawler/encounter.gd") and not node.cleared: return
	if hero.position.x > stage_width - 65:
		cleared = true; get_node("/root/PSX").set_flag(StringName("brawler:" + str(stage_id) + ":clear"), true); $HUD.victory()
func retry() -> void: get_node("/root/PSX").player_locked = false; get_tree().reload_current_scene()
func hud_text() -> String: return "%s  HP %d/%d  COINS %d" % [title, hero.health.current, hero.health.maximum, hero.inventory.count(&"coins")]
func hint_text() -> String: return "E/LB: save terminal  L/RB: item  Tab/Back: inventory" if hero.position.x < 110 else "J/X: attack  Space/A: jump  I/Y: grab  H/B: special"
func _draw() -> void:
	draw_rect(Rect2(0, 0, stage_width, 240), Color("20243c")); draw_rect(Rect2(0, 130, stage_width, 80), Color("4e5464"))
	for x in range(0, int(stage_width), 70):
		draw_rect(Rect2(x + 5, 40, 60, 88), Color("363953")); draw_rect(Rect2(x + 12, 54, 14, 24), Color("648594")); draw_rect(Rect2(x + 39, 54, 14, 24), Color("648594")); draw_line(Vector2(x, 132), Vector2(x + 35, 208), Color("636979"))
	draw_rect(Rect2(72, 104, 17, 26), Color("76c0b1")); draw_line(Vector2(0, 210), Vector2(stage_width, 210), Color("ab9e7f"), 2)
