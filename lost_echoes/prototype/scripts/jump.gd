extends RefCounted
## Animation follows vertical physics; horizontal momentum is captured at takeoff.
enum State { NONE, START, UP, DOWN, LAND }
var state := State.NONE
var elapsed := 0.0
var start_seconds := 0.12
var up_frame_seconds := 0.05
var down_frame_seconds := 0.06
var land_seconds := 0.16
var momentum := Vector3.ZERO
var facing := Vector3.FORWARD
var vertical_speed := 0.0
var launch_speed := 0.0
func is_active() -> bool: return state != State.NONE
func cancel() -> void:
	state = State.NONE; elapsed = 0.0; momentum = Vector3.ZERO; vertical_speed = 0.0
func begin(horizontal: Vector3, heading: Vector3, impulse: float) -> void:
	state = State.START; elapsed = 0.0
	momentum = horizontal; momentum.y = 0.0
	facing = heading; launch_speed = impulse; vertical_speed = 0.0
func begin_fall(horizontal: Vector3, heading: Vector3, falling_speed: float) -> void:
	state = State.DOWN; elapsed = 0.0; momentum = horizontal; momentum.y = 0.0
	facing = heading; vertical_speed = minf(0.0, falling_speed)
func tick(delta: float, gravity: float) -> Vector3:
	elapsed += delta
	match state:
		State.START:
			if elapsed >= start_seconds:
				state = State.UP; elapsed = 0.0; vertical_speed = launch_speed
		State.UP, State.DOWN:
			vertical_speed = maxf(-22.0, vertical_speed - gravity * delta)
			if state == State.UP and vertical_speed <= 0.0:
				state = State.DOWN; elapsed = 0.0
		State.LAND:
			if elapsed >= land_seconds:
				cancel()
	var horizontal := momentum
	if state == State.LAND: horizontal *= maxf(0.0, 1.0 - elapsed / land_seconds)
	return horizontal + Vector3.UP * vertical_speed
func after_move(grounded: bool, ceiling: bool, wall: bool, actual_velocity: Vector3) -> void:
	if state == State.LAND and not grounded:
		begin_fall(Vector3(actual_velocity.x, 0.0, actual_velocity.z), facing, actual_velocity.y)
		return
	if state not in [State.UP, State.DOWN]: return
	if grounded:
		state = State.LAND; elapsed = 0.0; vertical_speed = 0.0
		momentum = Vector3(actual_velocity.x, 0.0, actual_velocity.z)
	elif ceiling and state == State.UP:
		state = State.DOWN; elapsed = 0.0; vertical_speed = 0.0
	if wall: momentum = Vector3(actual_velocity.x, 0.0, actual_velocity.z)
func animation_frame() -> int:
	match state:
		State.START: return mini(3, int(elapsed / start_seconds * 4.0))
		State.UP: return int(elapsed / up_frame_seconds) % 4
		State.DOWN: return mini(3, int(elapsed / down_frame_seconds))
		State.LAND: return mini(3, int(elapsed / land_seconds * 4.0))
	return 0
