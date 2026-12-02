extends SceneTree
func _initialize() -> void:
	var builder := preload("res://addons/psx_toolkit/editor/side_builder.gd")
	var result := OK
	for kind in 3:
		var folder: String = ["platformer", "run_and_gun", "metroidvania"][kind]
		var generated: Dictionary = builder.generate("res://examples/" + folder, kind, true)
		print(folder, ": ", generated)
		result |= int(generated.error)
	quit(0 if result == OK else 1)
