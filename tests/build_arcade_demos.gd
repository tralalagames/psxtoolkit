extends SceneTree
func _initialize() -> void:
	var a := preload("res://addons/psx_toolkit/editor/shmup_builder.gd").generate("res://examples/shmup", true)
	var b := preload("res://addons/psx_toolkit/editor/brawler_builder.gd").generate("res://examples/brawler", true)
	print("Arcade builders: ", a, " / ", b); quit(0 if a.error == OK and b.error == OK else 1)
