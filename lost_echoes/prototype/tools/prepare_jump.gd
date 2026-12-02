extends SceneTree
## Converts only jump art. Physics controls elevation, not offsets baked into the atlas.
func _initialize() -> void:
	quit(0 if bake() == OK else 1)
static func bake() -> Error:
	for phase in ["start", "up", "down", "land"]:
		var art := Image.load_from_file("res://lost_echoes/prototype/art/source/hero-jump-%s.png" % phase)
		if art == null or art.is_empty(): return ERR_FILE_NOT_FOUND
		art.resize(256, 256, Image.INTERPOLATE_NEAREST)
		var result := art.save_png("res://lost_echoes/prototype/art/hero-jump-%s.png" % phase)
		print("Prepare jump ", phase, ": ", error_string(result))
		if result != OK: return result
	return OK
