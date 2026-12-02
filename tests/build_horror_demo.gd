extends SceneTree
func _initialize() -> void:
	var result := preload("res://addons/psx_toolkit/editor/horror_builder.gd").generate("res://examples/survival_horror", true)
	print("Horror build: ", result)
	quit(0 if result.error == OK else 1)
