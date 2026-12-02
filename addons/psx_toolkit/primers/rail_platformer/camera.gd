@tool
class_name PSXRailCamera
extends Camera3D
@export var target: Node3D
@export var movement_rail: PSXGameplayRail3D
@export var camera_rail: Path3D
@export var preset: PSXRailPreset
@export var map_mode := false
var _look := Vector3.ZERO
var _initialized := false
func _ready() -> void:
	if not Engine.is_editor_hint(): snap()
func _process(delta: float) -> void:
	if Engine.is_editor_hint() or target == null: return
	if get_node("/root/PSX").player_locked: return
	_update(delta, false)
func snap() -> void:
	if target != null and preset != null: _update(0, true)
func _update(delta: float, instant: bool) -> void:
	var desired: Vector3
	var focus: Vector3
	if map_mode:
		projection = Camera3D.PROJECTION_ORTHOGONAL
		size = preset.map_camera_size
		focus = Vector3(clampf(target.position.x * 0.15, -2, 2), 0, clampf(target.position.z * 0.15, -2, 2))
		desired = focus + Vector3(0, 22, 18)
	else:
		if movement_rail == null or camera_rail == null or camera_rail.curve == null: return
		projection = Camera3D.PROJECTION_PERSPECTIVE
		fov = preset.camera_fov
		var distance := movement_rail.nearest(target.global_position)
		var fraction := distance / maxf(0.01, movement_rail.length())
		desired = camera_rail.to_global(camera_rail.curve.sample_baked(fraction * camera_rail.curve.get_baked_length(), true))
		focus = movement_rail.point(distance + preset.camera_look_ahead)
		focus.y += preset.camera_target_height + (target.global_position.y - focus.y) * preset.camera_jump_follow
	var weight := 1.0 if instant or not _initialized else 1.0 - exp(-preset.camera_smoothing * delta)
	global_position = global_position.lerp(desired, weight)
	_look = _look.lerp(focus, weight)
	if global_position.distance_squared_to(_look) > 0.01: look_at(_look, Vector3.UP)
	_initialized = true
