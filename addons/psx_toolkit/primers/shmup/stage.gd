extends Node2D
@export var profile: PSXShmupProfile
@export var title := "STAR CHANNEL"
@export var stage_id: StringName = &"channel"
@export var waves: Array[PSXShmupWave] = []
@export var score_item: PSXItem
@export var power_item: PSXItem
@export_file("*.tscn") var next_scene := ""
var elapsed := 0.0
var spawned := {}
var cleared := false
var hero: PSXShmupPlayer
func _enter_tree() -> void: get_node("/root/PSX").saves.select_game(profile.save_profile)
func _ready() -> void:
	hero = $Player; hero.position = orient(Vector2(55, 120)); hero.state()
	$Entry.position = hero.position
	var hud := preload("res://addons/psx_toolkit/primers/arcade/hud.gd").new(); hud.name = "HUD"; hud.actor = hero; add_child(hud)
	if hero.inventory.show_inventory:
		var bag := preload("res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd").new(); bag.actor = hero; bag.toggle_action = &"pf_inventory"; add_child(bag)
	cleared = get_node("/root/PSX").get_flag(clear_key())
	if cleared: hud.victory()
func clear_key() -> StringName: return StringName("shmup:" + str(stage_id) + ":clear")
func orient(point: Vector2) -> Vector2: return Vector2(point.y * 426 / 240, (426 - point.x) * 240 / 426) if profile.vertical else point
func unorient(point: Vector2) -> Vector2: return Vector2(426 - point.y * 426 / 240, point.x * 240 / 426) if profile.vertical else point
func _physics_process(delta: float) -> void:
	if get_node("/root/PSX").player_locked or hero.dead or cleared: return
	elapsed += delta; var last := 0.0
	for w in waves.size():
		var wave := waves[w]; last = maxf(last, wave.at_seconds + wave.count * wave.interval)
		for i in wave.count:
			var key := StringName("shmup:%s:%d:%d" % [stage_id, w, i])
			if elapsed < wave.at_seconds + i * wave.interval or spawned.has(key): continue
			spawned[key] = true
			if get_node("/root/PSX").get_flag(key): continue
			var enemy: Node2D = wave.enemy_scene.instantiate() if wave.enemy_scene != null else preload("res://addons/psx_toolkit/primers/shmup/enemy.gd").new()
			enemy.definition = wave; enemy.key = key; enemy.lane = 120 if wave.boss else 55 + (i % 3) * 60; enemy.position = orient(Vector2(450, enemy.lane)); add_child(enemy)
	if not waves.is_empty() and elapsed > last and get_tree().get_nodes_in_group("shmup_enemy").is_empty():
		cleared = true; get_node("/root/PSX").set_flag(clear_key(), true)
		for shot in get_tree().get_nodes_in_group("shmup_bullet"): shot.queue_free()
		$HUD.victory()
	queue_redraw()
func spawn_shot(at: Vector2, direction: Vector2, hostile: bool, damage: int, speed: float) -> Node2D:
	var shot := preload("res://addons/psx_toolkit/primers/shmup/bullet.gd").new(); shot.position = at; shot.direction = direction; shot.hostile = hostile; shot.damage = damage; shot.speed = speed; add_child(shot); return shot
func defeated(enemy: Node) -> void:
	var psx := get_node("/root/PSX")
	if psx.get_flag(enemy.key): return
	psx.set_flag(enemy.key, true); hero.inventory.grant(score_item, enemy.definition.score)
	if enemy.definition.drops_power:
		var drop := preload("res://addons/psx_toolkit/primers/shmup/powerup.gd").new(); drop.position = enemy.position; drop.item = power_item; add_child(drop)
func can_save() -> bool: return cleared or waves.is_empty()
func interact() -> void:
	if can_save(): get_node("/root/PSX").saves.open_menu(hero, title)
func retry() -> void:
	hero.state().lives = profile.lives; hero.state().power = 0; get_node("/root/PSX").player_locked = false; get_tree().reload_current_scene()
func hud_text() -> String: return "%s  HP %d/%d  LIVES %d  SCORE %d" % [title, hero.health.current, hero.health.maximum, int(hero.state().lives), hero.inventory.count(score_item.id)]
func hint_text() -> String: return "J/X: fire  I/Y: bomb (%d)  Shift/RT: focus  Esc/Start: pause" % hero.inventory.count(&"bomb")
func _draw() -> void:
	draw_rect(Rect2(0, 0, 426, 240), Color("101b35"))
	for i in 55:
		var x := fposmod(i * 79 - elapsed * profile.scroll_speed * (0.3 + (i % 3) * 0.25), 426)
		draw_rect(Rect2(orient(Vector2(x, 25 + (i * 37) % 185)), Vector2.ONE * (1 + i % 2)), Color("536f91"))
	draw_rect(Rect2(0, 0, 426, 22), Color("0b1225")); draw_rect(Rect2(0, 218, 426, 22), Color("0b1225"))
