@tool
class_name PSXGameplayRail3D
extends Path3D
## A planar XZ movement spline. Jumping and platform height remain physical Y.
func length() -> float:
	return curve.get_baked_length() if curve != null else 0.0
func point(distance: float) -> Vector3:
	return to_global(curve.sample_baked(clampf(distance, 0, length()), true)) if curve != null else global_position
func tangent(distance: float) -> Vector3:
	var delta := point(distance + 0.08) - point(distance - 0.08)
	delta.y = 0
	return delta.normalized() if delta.length_squared() > 0.00001 else Vector3.RIGHT
func nearest(position: Vector3) -> float:
	var local := to_local(position)
	local.y = 0
	return curve.get_closest_offset(local) if curve != null else 0.0
func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if curve == null or curve.point_count < 2: warnings.append("Add at least two points to the movement Curve3D.")
	elif curve != null:
		for index in curve.point_count:
			if absf(curve.get_point_position(index).y) > 0.01: warnings.append("Keep movement points on local Y=0; use platforms and jumps for height."); break
	if not scale.is_equal_approx(Vector3.ONE): warnings.append("Keep rail scale at 1; edit curve points to change distance.")
	return warnings
