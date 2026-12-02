extends SceneTree

func _initialize() -> void:
	var result := preload("res://addons/psx_toolkit/editor/vector_shmup_builder.gd").generate("res://examples/vector_shmup", true)
	print("Copper Meridian build: ", result)
	quit(0 if result.error == OK else 1)
