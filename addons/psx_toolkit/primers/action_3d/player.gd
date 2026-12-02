class_name PSXAction3DPlayer
extends PSXHorrorPlayer
var paused := false
func _ready() -> void:
	super._ready()
	combat_view = 1
func _physics_process(delta: float) -> void:
	if dead: velocity = Vector3.ZERO; return
	if get_node("/root/PSX").player_locked or paused:
		velocity = Vector3.ZERO; mouse_motion = Vector2.ZERO; release_required = true; return
	if release_required:
		if Input.is_action_pressed("sh_fire") or Input.is_action_pressed("sh_interact") or Input.is_action_pressed("sh_jump"): return
		release_required = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var config := profile as PSXAction3DProfile
	health.tick(delta, {}); equipment.tick(delta, {}); combat.tick(delta, {})
	aiming = Input.is_action_pressed("sh_aim")
	var look := Input.get_vector("sh_look_left", "sh_look_right", "sh_look_up", "sh_look_down")
	cameras.look(look * profile.aim_speed * delta + mouse_motion * profile.mouse_sensitivity)
	mouse_motion = Vector2.ZERO
	var input := Input.get_vector("sh_left", "sh_right", "sh_up", "sh_down")
	var forward := Vector3(sin(cameras.yaw), 0, cos(cameras.yaw))
	var right := Vector3(-cos(cameras.yaw), 0, sin(cameras.yaw))
	var direction := (right * input.x - forward * input.y).limit_length()
	var speed := movement_speed() * (config.focused_speed_multiplier if aiming else 1.0)
	velocity.x = direction.x * speed; velocity.z = direction.z * speed
	if is_on_floor() and Input.is_action_just_pressed("sh_jump"): velocity.y = config.jump_speed
	else: velocity.y = maxf(-30, velocity.y - config.gravity * delta)
	move_and_slide()
	if aiming or Input.is_action_pressed("sh_fire"): facing = forward
	elif direction.length_squared() > 0.01: facing = direction.normalized()
	visual.rotation.y = atan2(facing.x, facing.z)
	(cameras as PSXAction3DCamera).track(delta)
	var gun := combat.weapon()
	if Input.is_action_just_pressed("sh_fire") or (gun != null and gun.automatic and Input.is_action_pressed("sh_fire")): combat.fire()
	if Input.is_action_just_pressed("sh_item"): equipment.use()
	if global_position.y < -15: receive_hit(health.maximum)
func movement_speed() -> float:
	return profile.walk_speed * (profile.run_multiplier if Input.is_action_pressed("sh_run") else 1.0)
func set_aiming(value: bool) -> void: aiming = value
func switch_view() -> void:
	cameras.yaw = atan2(facing.x, facing.z); cameras.pitch = -0.14
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_node("/root/PSX").player_locked and not paused: mouse_motion += event.relative
func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or dead: return
	if event.is_action_pressed("sh_pause") and (paused or not get_node("/root/PSX").player_locked):
		get_parent().get_node("HUD").toggle_pause(); get_viewport().set_input_as_handled(); return
	if paused or get_node("/root/PSX").player_locked: return
	if event.is_action_pressed("sh_view"): switch_view(); get_viewport().set_input_as_handled()
	if event.is_action_pressed("sh_interact") and not release_required:
		var target := nearest()
		if target != null:
			aiming = false; target.activate(self); get_viewport().set_input_as_handled()
func prepare_save_menu() -> void:
	super.prepare_save_menu(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func after_spawn() -> void:
	super.after_spawn(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
