@tool
class_name PSXSideEnemy
extends CharacterBody2D
@export var hit_points := 2
@export var speed := 24.0
@export var shooter := false
@export var stompable := true
@export var defeated_flag: StringName
var direction := -1.0
var shot_clock := 1.0
var dead := false
func _ready() -> void:
	if Engine.is_editor_hint(): return
	var psx := get_node("/root/PSX")
	if defeated_flag != &"" and psx.get_flag(defeated_flag): queue_free(); return
	add_to_group("side_enemy")
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or dead or get_node("/root/PSX").player_locked: return
	velocity.y = minf(velocity.y + 740 * delta, 380)
	if is_on_wall(): direction *= -1
	if is_on_floor():
		var edge := PhysicsRayQueryParameters2D.create(global_position + Vector2(direction * 14, -5), global_position + Vector2(direction * 14, 12), 1)
		if get_world_2d().direct_space_state.intersect_ray(edge).is_empty(): direction *= -1
	velocity.x = 0 if shooter else direction * speed
	move_and_slide()
	var player := get_tree().get_first_node_in_group("psx_player") as PSXSidePlayer
	if player == null or player.dead: return
	var offset := player.global_position - global_position
	if absf(offset.x) < 16 and offset.y > -24 and offset.y < 21:
		if stompable and player.preset.stomp and player.previous_fall > 0 and player.previous_feet.y <= global_position.y - 10:
			receive_hit(99, player, "stomp")
			player.bounce()
		else: player.receive_hit(1, self)
	shot_clock -= delta
	if shooter and shot_clock <= 0 and offset.length() < 230:
		shot_clock = 1.4
		var shot := preload("res://addons/psx_toolkit/primers/side_scroller/projectile.gd").new()
		shot.position = global_position + Vector2(0, -10)
		shot.direction = (player.global_position + Vector2(0, -12) - shot.position).normalized()
		shot.source = self
		shot.hostile = true
		shot.speed = 105
		shot.tint = Color("f29980")
		get_tree().current_scene.add_child(shot)
	queue_redraw()
func receive_hit(amount: int, _source: Node, _kind := "projectile") -> bool:
	if dead: return false
	hit_points -= amount
	if hit_points <= 0:
		dead = true
		collision_layer = 0
		hide()
		if defeated_flag != &"": get_node("/root/PSX").set_flag(defeated_flag, true)
	return true
func _draw() -> void:
	draw_rect(Rect2(-9, -16, 18, 16), Color("b97171") if shooter else Color("ca9a65"))
	draw_rect(Rect2(-7, -13, 14, 4), Color("f3d699"))
	draw_rect(Rect2(-5, -12, 3, 4), Color("1f2938"))
	draw_rect(Rect2(2, -12, 3, 4), Color("1f2938"))
	if shooter: draw_rect(Rect2(-13, -10, 26, 5), Color("9ca9ad"))
