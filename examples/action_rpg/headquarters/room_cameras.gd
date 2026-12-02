extends "res://addons/psx_toolkit/primers/action_rpg/cameras.gd"

## Keep the frame inside each cutaway set as Keiko approaches its edges.
@export var lateral_limit := 0.9
func _place_camera() -> void:
	var t := clampf(inverse_lerp(floor_depth.x, floor_depth.y, tracked_position.z), 0, 1)
	var carriage := rail.curve.sample_baked(t * rail.curve.get_baked_length(), true)
	var center_x := clampf(tracked_position.x * 0.62, -lateral_limit, lateral_limit)
	var focus := Vector3(center_x, 1.18, tracked_position.z * .47 - .52)
	var room := actor.get_parent_node_3d()
	fallback.look_at_from_position(rail.to_global(carriage) + room.global_basis.x * center_x,
			room.to_global(focus + framing_offset * 0.55), room.global_basis.y.normalized())
