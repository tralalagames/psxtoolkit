@tool
class_name PSXRPGFieldCamera
extends Camera3D
@export var target: Node3D
@export var guide: Path3D
@export var camera_path: Path3D
@export_range(0.1, 20) var smoothing := 5.0
@export var focus_height := 0.8
var initialized := false
func _ready() -> void:
	if not Engine.is_editor_hint(): snap()
func _process(delta: float) -> void:
	if Engine.is_editor_hint() or get_node("/root/PSX").player_locked: return
	_update(delta, false)
func snap() -> void: _update(0, true)
func _update(delta: float, instant: bool) -> void:
	if target == null or guide == null or camera_path == null or guide.curve == null or camera_path.curve == null: return
	var local := guide.to_local(target.global_position)
	local.y = 0
	var fraction := guide.curve.get_closest_offset(local) / maxf(0.01, guide.curve.get_baked_length())
	var desired := camera_path.to_global(camera_path.curve.sample_baked(fraction * camera_path.curve.get_baked_length(), true))
	global_position = global_position.lerp(desired, 1.0 if instant or not initialized else 1.0 - exp(-smoothing * delta))
	look_at(target.global_position + Vector3.UP * focus_height, Vector3.UP)
	initialized = true
