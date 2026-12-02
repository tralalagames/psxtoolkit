extends SceneTree
func _initialize() -> void:
	var generated := preload("res://addons/psx_toolkit/editor/rail_builder.gd").generate("res://examples/platformer_3d", true)
	print("3D platformer generation: ", generated)
	quit(0 if generated.get("error", FAILED) == OK else 1)
