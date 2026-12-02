extends Node2D
var direction := Vector2.RIGHT
var speed := 260.0
var damage := 1
var hostile := false
var life := 2.5
var tint := Color("f6d28a")
var source: Node
func _physics_process(delta: float) -> void:
	var psx := get_node("/root/PSX")
	if psx.player_locked: return
	life -= delta
	if life <= 0: queue_free(); return
	var next := global_position + direction * speed * delta
	var query := PhysicsRayQueryParameters2D.create(global_position, next, 1 | (2 if hostile else 4))
	if is_instance_valid(source) and source is CollisionObject2D: query.exclude = [source.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		if hit.collider.has_method("receive_hit"): hit.collider.receive_hit(damage, source, "projectile")
		queue_free()
		return
	global_position = next
	queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(-4, -2, 8, 4), tint)
	draw_rect(Rect2(-1, -1, 3, 2), Color.WHITE)
