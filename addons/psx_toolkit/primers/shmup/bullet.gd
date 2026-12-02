extends Node2D
var direction := Vector2.LEFT
var speed := 90.0
var damage := 1
var hostile := false
func _ready() -> void: add_to_group("shmup_bullet")
func _physics_process(delta: float) -> void:
	if get_node("/root/PSX").player_locked: return
	var previous := position; position += direction * speed * delta
	var targets := get_tree().get_nodes_in_group("psx_player" if hostile else "shmup_enemy")
	for target in targets:
		if target.dead: continue
		var closest := Geometry2D.get_closest_point_to_segment(target.position, previous, position)
		if closest.distance_to(target.position) <= (5 if hostile else target.radius): target.receive_hit(damage, self); queue_free(); return
	if not Rect2(-40, -40, 506, 320).has_point(position): queue_free()
func _draw() -> void: draw_circle(Vector2.ZERO, 3 if hostile else 2, Color("f08b87") if hostile else Color("8ce9f2"))
