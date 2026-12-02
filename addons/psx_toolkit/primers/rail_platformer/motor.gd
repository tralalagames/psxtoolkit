class_name PSXRailMotor
extends PSXAdventureModule
var progress := 0.0
var speed := 0.0
var coyote := 0.0
var buffer := 0.0
func tick(delta: float, frame: Dictionary) -> void:
	var config: PSXRailPreset = actor.preset
	var input := Vector2(float(frame.get("move", 0)), float(frame.get("vertical", 0)))
	var maximum := config.run_speed if frame.get("run", false) else config.walk_speed
	if actor.map_mode:
		input = input.limit_length()
		var camera: Camera3D = actor.get_viewport().get_camera_3d()
		var right := camera.global_basis.x if camera != null else Vector3.RIGHT
		var backward := camera.global_basis.z if camera != null else Vector3.BACK
		right.y = 0
		backward.y = 0
		var desired := (right.normalized() * input.x + backward.normalized() * input.y).limit_length() * maximum
		actor.velocity.x = move_toward(actor.velocity.x, desired.x, config.acceleration * delta)
		actor.velocity.z = move_toward(actor.velocity.z, desired.z, config.acceleration * delta)
		if desired.length_squared() > 0.01: actor.facing = desired.normalized()
	else:
		if actor.rail == null or actor.rail.length() < 0.1: return
		speed = move_toward(speed, input.x * maximum, config.acceleration * delta)
		var next: Vector3 = actor.rail.point(progress + speed * delta)
		actor.velocity.x = (next.x - actor.global_position.x) / delta
		actor.velocity.z = (next.z - actor.global_position.z) / delta
		if absf(input.x) > 0.15: actor.facing = actor.rail.tangent(progress) * signf(input.x)
		coyote = config.coyote_seconds if actor.is_on_floor() else maxf(0, coyote - delta)
		buffer = config.buffer_seconds if frame.get("jump", false) else maxf(0, buffer - delta)
		if coyote > 0 and buffer > 0:
			actor.velocity.y = config.jump_speed
			coyote = 0
			buffer = 0
		if frame.get("jump_up", false) and actor.velocity.y > 0: actor.velocity.y *= config.jump_cut
	actor.velocity.y = maxf(actor.velocity.y - config.gravity * delta, -30)
	actor.move_and_slide()
	if not actor.map_mode and actor.rail != null: progress = actor.rail.nearest(actor.global_position)
func cancel_action() -> void:
	speed = 0
	coyote = 0
	buffer = 0
	if actor != null: actor.velocity = Vector3.ZERO
