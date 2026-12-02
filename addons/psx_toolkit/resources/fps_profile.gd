@tool
class_name PSXFPSProfile
extends PSXAction3DProfile
@export_range(0.5, 2.0, 0.05) var eye_height := 1.55
@export_range(50, 110) var field_of_view := 80.0
@export_range(30, 90) var zoom_field_of_view := 55.0
@export var invert_look_y := false
@export var show_view_weapon := true
func _validate_property(property: Dictionary) -> void:
	if property.name in ["combat_view", "allow_view_switch", "shoulder_offset", "shoulder_fov", "camera_distance", "focused_distance", "camera_height", "camera_smoothing"]:
		property.usage &= ~PROPERTY_USAGE_EDITOR
