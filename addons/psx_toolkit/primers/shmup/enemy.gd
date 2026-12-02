extends Node2D
var definition: PSXShmupWave
var key: StringName
var health := 3
var radius := 12.0
var dead := false
var elapsed := 0.0
var fire_clock := 0.8
var lane := 120.0
func _ready() -> void:
	add_to_group("shmup_enemy"); health = definition.hit_points; radius = 26 if definition.boss else 12
func _physics_process(delta: float) -> void:
	var psx := get_node("/root/PSX")
	if dead or psx.player_locked: return
	elapsed += delta; fire_clock -= delta
	var at: Vector2 = get_parent().unorient(position)
	at.x -= definition.speed * delta
	if definition.boss: at.x = maxf(at.x, 350)
	at.y = lane + sin(elapsed * 2) * (35 if definition.boss else 14)
	position = get_parent().orient(at)
	if fire_clock <= 0:
		fire_clock = definition.fire_interval * (0.6 if definition.boss and health < definition.hit_points / 2 else 1)
		fire()
	var hero := get_tree().get_first_node_in_group("psx_player")
	if hero != null and hero.position.distance_to(position) < radius + 5: hero.receive_hit(1, self)
	if at.x < -30: dead = true; queue_free()
	queue_redraw()
func fire() -> void:
	var hero := get_tree().get_first_node_in_group("psx_player")
	if hero == null or hero.dead: return
	var aim: Vector2 = (hero.position - position).normalized()
	var pattern: int = definition.pattern
	if definition.boss and health < definition.hit_points / 2: pattern = PSXShmupWave.Pattern.RING
	var angles: Array[float] = [0.0]
	if pattern == PSXShmupWave.Pattern.FAN: angles.assign([-0.3, 0.0, 0.3])
	if pattern == PSXShmupWave.Pattern.RING:
		angles.clear()
		for i in 10: angles.append(i * TAU / 10)
	for angle in angles: get_parent().spawn_shot(position, aim.rotated(angle), true, 1, definition.bullet_speed)
func receive_hit(amount: int, _source: Node = null) -> bool:
	if dead: return false
	health -= amount
	if health <= 0:
		dead = true; get_parent().defeated(self); queue_free()
	return true
func _draw() -> void:
	if get_node_or_null("Visual") != null: return
	draw_colored_polygon(PackedVector2Array([Vector2(-radius, 0), Vector2(0, -radius), Vector2(radius, -radius * 0.65), Vector2(radius, radius * 0.65), Vector2(0, radius)]), Color("b55f76"))
	draw_circle(Vector2.ZERO, radius * 0.35, Color("f8be83"))
	if definition.boss: draw_rect(Rect2(-25, -34, 50 * maxf(0, float(health) / definition.hit_points), 3), Color("f5d68d"))
