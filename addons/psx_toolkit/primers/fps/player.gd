class_name PSXFPSPlayer
extends PSXAction3DPlayer
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_node("/root/PSX").player_locked and not paused:
		# Keep sensitivity independent of the 426x240 viewport's display scale.
		mouse_motion += event.screen_relative
func _physics_process(delta: float) -> void:
	if dead: velocity = Vector3.ZERO; return
	if get_node("/root/PSX").player_locked or paused:
		velocity = Vector3.ZERO; mouse_motion = Vector2.ZERO; release_required = true; return
	if release_required:
		if Input.is_action_pressed("sh_fire") or Input.is_action_pressed("sh_interact") or Input.is_action_pressed("sh_jump") or Input.is_action_pressed("fps_reload"): return
		release_required = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var config := profile as PSXFPSProfile
	health.tick(delta, {}); equipment.tick(delta, {}); combat.tick(delta, {})
	aiming = Input.is_action_pressed("sh_aim")
	var look := Input.get_vector("sh_look_left", "sh_look_right", "sh_look_up", "sh_look_down") * profile.aim_speed * delta + mouse_motion * profile.mouse_sensitivity
	if config.invert_look_y: look.y = -look.y
	cameras.look(look); mouse_motion = Vector2.ZERO
	facing = Vector3(sin(cameras.yaw), 0, cos(cameras.yaw))
	var right := Vector3(-cos(cameras.yaw), 0, sin(cameras.yaw))
	var input := Input.get_vector("sh_left", "sh_right", "sh_up", "sh_down")
	var direction := (right * input.x - facing * input.y).limit_length()
	var speed := config.walk_speed * (config.run_multiplier if Input.is_action_pressed("sh_run") else 1.0) * (config.focused_speed_multiplier if aiming else 1.0)
	velocity.x = direction.x * speed; velocity.z = direction.z * speed
	if is_on_floor() and Input.is_action_just_pressed("sh_jump"): velocity.y = config.jump_speed
	else: velocity.y = maxf(-30, velocity.y - config.gravity * delta)
	move_and_slide(); cameras.track(delta)
	if Input.is_action_just_pressed("fps_next"): cycle_weapon(1)
	if Input.is_action_just_pressed("fps_previous"): cycle_weapon(-1)
	if Input.is_action_just_pressed("fps_reload"): combat.reload()
	var gun := combat.weapon()
	if Input.is_action_just_pressed("sh_fire") or (gun != null and gun.automatic and Input.is_action_pressed("sh_fire")): combat.fire()
	if Input.is_action_just_pressed("sh_item"): equipment.use()
	if global_position.y < -15: receive_hit(health.maximum)
func cycle_weapon(step: int) -> void:
	var weapons: Array[StringName] = []
	for id in inventory.catalog():
		if inventory.count(id) > 0 and inventory.catalog()[id].behavior is PSXHorrorWeapon: weapons.append(id)
	if weapons.is_empty(): return
	var current := inventory.equipped(&"weapon")
	var index := weapons.find(current.id) if current != null else -1
	inventory.equip(&"weapon", weapons[posmod(index + step, weapons.size())])
func nearest() -> Node:
	# Only interact with nearby objects in front of the player, through clear space.
	var result: Node; var closest := 2.4
	if cameras == null: return null
	var origin := cameras.shoulder.global_position
	for marker in get_tree().get_nodes_in_group("sh_interactable"):
		if not marker.available(): continue
		var target: Vector3 = marker.global_position + Vector3.UP * 0.75
		var distance := origin.distance_to(target)
		if distance >= closest or (target - origin).normalized().dot(cameras.direction()) < 0.55: continue
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin, target, 1, [get_rid()]))
		if hit.is_empty(): result = marker; closest = distance
	return result
func prepare_save_menu() -> void:
	super.prepare_save_menu(); mouse_motion = Vector2.ZERO
	if combat is PSXFPSCombat: combat.cancel_reload()
func _die() -> void:
	prepare_save_menu(); super._die()
func validate_player_save(data: Dictionary) -> String:
	var error := super.validate_player_save(data)
	if not error.is_empty(): return error
	var state = data.get("game_state", {}).get("fps", {"magazines": {}})
	if not state is Dictionary or not state.get("magazines") is Dictionary: return "Invalid weapon magazine state."
	for id in state.magazines:
		var rounds = state.magazines[id]
		if not data.catalog.has(id) or not (rounds is int or rounds is float) or not is_finite(rounds) or rounds != floor(rounds) or rounds < 0: return "Invalid magazine ammunition."
		var item: PSXItem = load(data.catalog[id])
		if item == null or not item.behavior is PSXFPSWeapon or rounds > item.behavior.magazine_size: return "Magazine exceeds weapon capacity."
	return ""
