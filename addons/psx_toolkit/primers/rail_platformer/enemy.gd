class_name PSXRailEnemy
extends CharacterBody3D
@export var rail: PSXGameplayRail3D
@export var start_distance := 6.0
@export var patrol_radius := 1.0
@export var speed := 1.0
@export var hit_points := 2
@export var stompable := true
@export var shooter := false
@export var defeated_flag: StringName
var dead := false
var progress := 0.0
var direction := 1.0
var shot_left := 1.5
func _ready() -> void:
	if defeated_flag != &"" and get_node("/root/PSX").get_flag(defeated_flag): queue_free(); return
	add_to_group("rail_enemy")
	progress = start_distance
func _physics_process(delta: float) -> void:
	if dead or get_node("/root/PSX").player_locked: return
	if progress > start_distance + patrol_radius: direction = -1
	if progress < start_distance - patrol_radius: direction = 1
	if rail != null:
		var next := rail.point(progress + (0 if shooter else direction * speed * delta))
		velocity.x = (next.x - global_position.x) / maxf(delta, 0.001)
		velocity.z = (next.z - global_position.z) / maxf(delta, 0.001)
	velocity.y = maxf(-30, velocity.y - 22 * delta)
	move_and_slide()
	if rail != null: progress = rail.nearest(global_position)
	var player := get_tree().get_first_node_in_group("psx_player") as PSXRailPlayer
	if player == null or player.dead: return
	var offset := player.global_position - global_position
	if Vector2(offset.x, offset.z).length() < 0.7 and offset.y > -1.2 and offset.y < 0.82:
		if stompable and player.preset.stomp and player.previous_fall < -0.1 and player.previous_feet.y > global_position.y + 0.7:
			receive_hit(99, player, "stomp")
			player.bounce()
		else: player.receive_hit(1, self)
	shot_left -= delta
	if shooter and shot_left <= 0 and offset.length() < 12:
		shot_left = 1.8
		var shot := preload("res://addons/psx_toolkit/primers/rail_platformer/projectile.gd").new()
		shot.position = global_position + Vector3.UP * 0.6
		shot.direction = (player.global_position + Vector3.UP * 0.6 - shot.position).normalized()
		shot.hostile = true
		shot.source = self
		shot.speed = 6
		get_tree().current_scene.add_child(shot)
func receive_hit(amount: int, _source: Node = null, _kind := "stomp") -> bool:
	if dead: return false
	hit_points -= amount
	if hit_points <= 0:
		dead = true
		collision_layer = 0
		hide()
		if defeated_flag != &"": get_node("/root/PSX").set_flag(defeated_flag, true)
	return true
