class_name PSXBrawlerPlayer
extends PSXArcadePlayer
func step(delta: float) -> void:
	var move := Input.get_vector("pf_left", "pf_right", "pf_up", "pf_down")
	if absf(move.x) > 0.1: facing = Vector2(signf(move.x), 0)
	if Input.is_action_just_pressed("pf_jump") and height <= 0 and not is_instance_valid(combat.held): vertical_speed = profile.jump_speed
	if height > 0 or vertical_speed > 0:
		height = maxf(0, height + vertical_speed * delta); vertical_speed -= profile.gravity * delta
	velocity = move * (profile.run_speed if Input.is_action_pressed("pf_run") else profile.walk_speed)
	if is_instance_valid(combat.held): velocity *= 0.25
	move_and_slide(); position = position.clamp(Vector2(15, 135), Vector2(get_parent().stage_width - 15, 205))
	var arena: Node = get_parent().active_arena()
	if arena != null: position.x = clampf(position.x, arena.start_x + 10, arena.end_x - 10)
	if Input.is_action_just_pressed("pf_attack"): combat.attack()
	if Input.is_action_just_pressed("pf_ability"): combat.grab()
	if Input.is_action_just_pressed("bf_special"): combat.special()
	z_index = int(position.y)
func receive_hit(amount: int, source: Node = null) -> bool:
	if height > 10: return false
	if super.receive_hit(amount, source): combat.cancel_action(); return true
	return false
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.4)); draw_circle(Vector2.ZERO, 10, Color(0, 0, 0, 0.3)); draw_set_transform(Vector2.ZERO)
	if visual.get_child_count() > 0: return
	var tint := Color("78b9c2") if health.invulnerability <= 0 else Color("f4c47d")
	draw_rect(Rect2(-8, -25 - height, 16, 22), tint); draw_circle(Vector2(0, -30 - height), 7, Color("ebc697"))
	draw_rect(Rect2(Vector2(facing.x * (18 if combat.cooldown > 0.12 else 9) - 3, -20 - height), Vector2(7, 6)), Color("ebc697"))
	draw_rect(Rect2(-7, -5 - height, 5, 6), Color("343c59")); draw_rect(Rect2(2, -5 - height, 5, 6), Color("343c59"))
