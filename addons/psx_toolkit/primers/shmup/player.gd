class_name PSXShmupPlayer
extends PSXArcadePlayer
var shot_clock := 0.0
var bomb_clock := 0.0
func state() -> Dictionary:
	var psx := get_node("/root/PSX")
	if not psx.game_state.has("shmup"): psx.game_state.shmup = {"lives": profile.lives, "power": 0}
	return psx.game_state.shmup
func step(delta: float) -> void:
	if get_parent().cleared: return
	var config := profile as PSXShmupProfile
	var move := Input.get_vector("pf_left", "pf_right", "pf_up", "pf_down")
	position += move * config.walk_speed * (config.focus_speed_multiplier if Input.is_action_pressed("pf_run") else 1.0) * delta
	position = position.clamp(Vector2(12, 30), Vector2(414, 205))
	shot_clock = maxf(0, shot_clock - delta); bomb_clock = maxf(0, bomb_clock - delta)
	if Input.is_action_pressed("pf_attack"): shoot()
	if Input.is_action_just_pressed("pf_ability"): bomb()
func shoot() -> bool:
	if shot_clock > 0 or dead or get_node("/root/PSX").player_locked or get_parent().cleared: return false
	var config := profile as PSXShmupProfile
	var gun := inventory.equipped(&"weapon")
	var damage := config.shot_damage; var interval := config.fire_interval
	if gun != null and gun.behavior is PSXSideWeapon: damage = gun.behavior.damage; interval = gun.behavior.cooldown
	shot_clock = interval
	var forward := Vector2.UP if config.vertical else Vector2.RIGHT
	var power := int(state().power)
	for angle in ([0.0] if power == 0 else ([-0.12, 0.12] if power == 1 else [-0.2, 0.0, 0.2])):
		get_parent().spawn_shot(position + forward * 12, forward.rotated(angle), false, damage, config.shot_speed)
	return true
func bomb() -> bool:
	if bomb_clock > 0 or dead or get_node("/root/PSX").player_locked or not inventory.consume(&"bomb"): return false
	bomb_clock = 0.6; health.invulnerability = 1.5
	for shot in get_tree().get_nodes_in_group("shmup_bullet"):
		if shot.hostile: shot.queue_free()
	for enemy in get_tree().get_nodes_in_group("shmup_enemy"): enemy.receive_hit(profile.bomb_damage, self)
	message.emit("BOMB / hostile shots cleared"); return true
func _die() -> void:
	state().lives = int(state().lives) - 1
	if state().lives <= 0: super._die(); return
	state().power = maxi(0, int(state().power) - 1); health.current = health.maximum; health.invulnerability = 2
	position = get_parent().orient(Vector2(55, 120)); message.emit("Ship lost / %d lives" % int(state().lives))
	for shot in get_tree().get_nodes_in_group("shmup_bullet"):
		if shot.hostile: shot.queue_free()
func _draw() -> void:
	if visual != null and visual.get_child_count() > 0: return
	var config := profile as PSXShmupProfile
	var points := PackedVector2Array([Vector2(13, 0), Vector2(-10, -9), Vector2(-5, 0), Vector2(-10, 9)])
	if config.vertical:
		for i in points.size(): points[i] = points[i].rotated(-PI / 2)
	draw_colored_polygon(points, Color("f7d692") if health.invulnerability <= 0 else Color("a5f1ed"))
	draw_circle(Vector2.ZERO, 3, Color("4389ab"))
func validate_player_save(data: Dictionary) -> String:
	var saved = data.get("game_state", {}).get("shmup", {"lives": 3, "power": 0})
	if not saved is Dictionary: return "Invalid ship state."
	for key in ["lives", "power"]:
		var value = saved.get(key)
		if not (value is int or value is float) or not is_finite(value) or value != floor(value) or value < 0 or value > (9 if key == "lives" else 2): return "Invalid ship upgrade or lives."
	return ""
