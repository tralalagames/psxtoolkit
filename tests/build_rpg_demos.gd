extends SceneTree
func _initialize() -> void:
	var failed := false
	for three_d in [false, true]:
		var result := preload("res://addons/psx_toolkit/editor/rpg_builder.gd").generate("res://examples/rpg_3d" if three_d else "res://examples/rpg_2d", three_d, true)
		print("RPG generation: ", result)
		failed = failed or result.get("error", FAILED) != OK
	quit(1 if failed else 0)
