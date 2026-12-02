extends SceneTree

func _initialize() -> void:
	var result := preload("res://addons/psx_toolkit/editor/stealth_shooter_builder.gd").generate("res://examples/stealth_shooter", true)
	print("Night Signal build: ", result)
	quit(0 if result.error == OK else 1)
