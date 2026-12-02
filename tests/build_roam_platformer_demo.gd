extends SceneTree

func _initialize() -> void:
	var result := preload("res://addons/psx_toolkit/editor/roam_platformer_builder.gd").generate("res://examples/roam_platformer", true)
	print("Bellwind Isle build: ", result)
	quit(0 if result.error == OK else 1)
