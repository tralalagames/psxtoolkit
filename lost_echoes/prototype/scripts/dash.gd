extends RefCounted
## Animation and momentum only; the CharacterBody still owns collision and gravity.
enum State { NONE, START, DASH, STOP }
var state := State.NONE
var elapsed := 0.0
var direction := Vector3.FORWARD
var facing := Vector3.FORWARD
var start_seconds := 0.18
var stop_seconds := 0.28
var loop_frame_seconds := 0.08
var stop_speed := 0.0
var current_speed := 0.0
var blocked := false
var blocked_direction := Vector3.ZERO
func is_committed() -> bool: return state != State.NONE
func cancel() -> void:
	state = State.NONE; elapsed = 0.0; current_speed = 0.0; blocked = false
func tick(delta: float, input_direction: Vector3, held: bool, grounded: bool, speed: float, desired_facing: Vector3) -> Vector3:
	var wants_dash := held and input_direction.length_squared() > 0.01
	if blocked and (not wants_dash or input_direction.normalized().dot(blocked_direction) < 0.8): blocked = false
	if not grounded:
		cancel()
		return Vector3.ZERO
	match state:
		State.NONE:
			if wants_dash and not blocked:
				state = State.START; elapsed = 0.0
				direction = input_direction.normalized(); facing = desired_facing
		State.START:
			if not wants_dash:
				cancel()
				return Vector3.ZERO
			elapsed += delta
			if elapsed >= start_seconds:
				state = State.DASH; elapsed = 0.0; current_speed = speed
		State.DASH:
			if not wants_dash:
				begin_stop()
			else:
				# Keep the heading chosen at wind-up until braking has finished.
				elapsed += delta; current_speed = speed
		State.STOP:
			elapsed += delta
			current_speed = stop_speed * maxf(0.0, 1.0 - elapsed / stop_seconds)
			if elapsed >= stop_seconds:
				state = State.NONE; elapsed = 0.0; current_speed = 0.0
	return direction * current_speed
func begin_stop() -> void:
	if state != State.DASH: return
	state = State.STOP; elapsed = 0.0; stop_speed = current_speed
func hit_wall() -> void:
	if state != State.DASH: return
	blocked = true; blocked_direction = direction
	begin_stop()
func animation_frame() -> int:
	match state:
		State.START: return mini(3, int(elapsed / start_seconds * 4.0))
		State.DASH: return int(elapsed / loop_frame_seconds) % 4
		State.STOP: return mini(3, int(elapsed / stop_seconds * 4.0))
	return 0
