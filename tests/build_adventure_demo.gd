extends SceneTree
func _initialize() -> void:
	var result := preload("res://addons/psx_toolkit/editor/adventure_builder.gd").generate("res://examples/adventure", true)
	print("Adventure primer generation: ", result)
	quit(0 if result.error == OK else 1)
