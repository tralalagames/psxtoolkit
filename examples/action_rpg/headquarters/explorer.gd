extends PSXActionRPGPlayer

func open_commands() -> void:
	pass # The sidearm is unavailable inside headquarters.

# Keiko has turned in her badge and sidearm for the headquarters opening.
func _physics_process(delta: float) -> void:
	if get_node("/root/PSX").player_locked:
		velocity = Vector3.ZERO
		visual.locomotion(Vector3.ZERO, false, false)
		return
	release_required = release_required and Input.is_action_pressed("sh_interact")
	var axis := Input.get_vector("sh_left", "sh_right", "sh_up", "sh_down")
	var direction := _direction(axis, cameras.fixed.global_basis)
	var running := Input.is_action_pressed("sh_run")
	var speed := profile.walk_speed * (profile.run_multiplier if running else 1.0)
	velocity = direction * speed + Vector3.UP * maxf(-15.0, velocity.y - 24.0 * delta)
	move_and_slide()
	if direction.length_squared() > 0.001:
		facing = direction.normalized()
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-15.0 * delta))
	visual.locomotion(visual.global_basis.inverse() * get_real_velocity(), running, false)
