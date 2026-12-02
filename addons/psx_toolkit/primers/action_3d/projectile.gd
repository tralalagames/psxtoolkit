extends Node3D
var direction := Vector3.ZERO
var speed := 6.0
var damage := 15
var life := 5.0
var source: Node
func _physics_process(delta: float) -> void:
	if get_node("/root/PSX").player_locked: return
	var actor := get_tree().get_first_node_in_group("psx_player")
	if actor == null or actor.dead: return
	life -= delta
	if life <= 0: queue_free(); return
	var next := global_position + direction * speed * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, next, 1 | 2))
	if not hit.is_empty():
		if hit.collider.has_method("receive_hit"): hit.collider.receive_hit(damage, source if is_instance_valid(source) else null)
		queue_free(); return
	global_position = next
