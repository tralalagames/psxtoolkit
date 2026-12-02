extends Node2D
var direction := Vector2.RIGHT
var speed := 65.0
var source: Node
var targets_player := true
var damage := 1
var tint := Color("f8bb72")
var life := 3.5
func _ready() -> void:
	z_index = 3
func _physics_process(delta: float) -> void:
	var director := get_node_or_null("/root/PSX")
	if director != null and director.player_locked: return
	life -= delta
	if life <= 0 or (is_instance_valid(source) and source.get("dead") == true):
		queue_free()
		return
	var next := global_position + direction * speed * delta
	var query := PhysicsRayQueryParameters2D.create(global_position, next, 1)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		queue_free()
		return
	global_position = next
	var player := get_tree().get_first_node_in_group("psx_player") as PSXAdventurePlayer
	if targets_player and player != null and global_position.distance_to(player.global_position) < 10:
		if player.receive_hit(damage, source, "projectile"): queue_free()
	if not targets_player:
		for body in get_tree().get_nodes_in_group("adv_damageable"):
			if body == source or body is PSXAdventurePlayer: continue
			if body.global_position.distance_to(global_position) < 14 and body.has_method("receive_hit"):
				body.receive_hit(damage, source, "projectile")
				queue_free()
				return
	queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(-3, -5, 6, 6), tint)
	draw_rect(Rect2(-1, -4, 2, 3), Color("fff2ba"))
