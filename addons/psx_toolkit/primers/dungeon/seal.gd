extends StaticBody3D
@export var open_flag: StringName
func _process(_delta: float) -> void:
	var opened: bool = get_node("/root/PSX").get_flag(open_flag)
	visible = not opened; collision_layer = 0 if opened else 1
