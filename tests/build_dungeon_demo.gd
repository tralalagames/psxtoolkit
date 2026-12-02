extends SceneTree
func _initialize() -> void:
	var result := preload("res://addons/psx_toolkit/editor/dungeon_builder.gd").generate("res://examples/dungeon", true)
	print("Dungeon builder: ", result); quit(0 if result.error == OK else 1)
