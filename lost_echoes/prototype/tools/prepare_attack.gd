extends SceneTree
## Only converts attack art; leaves authored scenes and resources intact.
func _initialize() -> void:
	var art := Image.load_from_file("res://lost_echoes/prototype/art/source/hero-attack.png")
	if art == null or art.is_empty(): quit(1); return
	art.resize(256, 256, Image.INTERPOLATE_NEAREST)
	var result := art.save_png("res://lost_echoes/prototype/art/hero-attack.png")
	print("Prepare attack atlas: ", error_string(result))
	quit(0 if result == OK else 1)
