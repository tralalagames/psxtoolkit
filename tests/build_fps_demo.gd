extends SceneTree
func _initialize() -> void:
	var result := preload("res://addons/psx_toolkit/editor/fps_builder.gd").generate("res://examples/fps", true)
	print("FPS generation: ", result)
	quit(0 if result.error == OK else 1)
