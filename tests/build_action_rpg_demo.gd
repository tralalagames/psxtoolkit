extends SceneTree

func _initialize() -> void:
	var result := preload("res://addons/psx_toolkit/editor/action_rpg_builder.gd").generate("res://examples/action_rpg", true, true)
	print("Final Broadcast build: ", result)
	quit(0 if result.error == OK else 1)
