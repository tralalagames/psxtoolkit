@tool
extends Node2D
@export var start_x := 200.0
@export var end_x := 470.0
@export var clear_flag: StringName
var active := false
var cleared := false
func _ready() -> void:
	if not Engine.is_editor_hint(): cleared = get_node("/root/PSX").get_flag(clear_flag)
func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or cleared or get_node("/root/PSX").player_locked: return
	var hero := get_tree().get_first_node_in_group("psx_player")
	if hero == null or hero.dead: return
	if not active and hero.position.x >= start_x: active = true; hero.message.emit("Clear the encounter to open the way")
	if active:
		for enemy in get_children():
			if enemy is PSXBrawlerEnemy and not enemy.dead: return
		cleared = true; active = false; get_node("/root/PSX").set_flag(clear_flag, true); hero.message.emit("GO! / encounter cleared")
	queue_redraw()
func _draw() -> void:
	if active:
		for x in [start_x, end_x]: draw_line(Vector2(x, 130), Vector2(x, 210), Color("e7b378"), 3)
