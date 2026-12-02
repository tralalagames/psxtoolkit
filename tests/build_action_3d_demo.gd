extends SceneTree
func _initialize() -> void:
	var result := preload("res://addons/psx_toolkit/editor/action_3d_builder.gd").generate("res://examples/action_3d", true)
	print("Action 3D build: ", result); quit(0 if result.error == OK else 1)
