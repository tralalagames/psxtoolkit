extends SceneTree
## Converts only the three dash sheets; does not rebuild authored scenes/resources.
func _initialize() -> void:
	quit(0 if bake() == OK else 1)
static func bake() -> Error:
	var correction := Image.load_from_file("res://lost_echoes/prototype/art/source/hero-dash-north-correction.png")
	if correction == null or correction.is_empty(): return ERR_FILE_NOT_FOUND
	for phase in ["start", "loop", "stop"]:
		var art := Image.load_from_file("res://lost_echoes/prototype/art/source/hero-dash-%s.png" % phase)
		if art == null or art.is_empty(): return ERR_FILE_NOT_FOUND
		art.resize(256, 256, Image.INTERPOLATE_NEAREST)
		if phase != "stop":
			# Pack the image-generated correction into ONLY the north-facing row.
			var row := 0 if phase == "start" else 1
			var cell_width := correction.get_width() / 4
			var cell_height := correction.get_height() / 2
			var north := Image.create(256, 64, false, Image.FORMAT_RGBA8)
			for column in 4:
				var frame := correction.get_region(Rect2i(column * cell_width, row * cell_height, cell_width, cell_height))
				frame.resize(64, 64, Image.INTERPOLATE_NEAREST); frame.convert(Image.FORMAT_RGBA8)
				# Match the existing sheets' foot registration rather than floating above the ground.
				var baseline := frame.get_used_rect().end.y
				north.blit_rect(frame, Rect2i(0, 0, 64, 64), Vector2i(column * 64, 62 - baseline))
			art.convert(Image.FORMAT_RGBA8)
			art.blit_rect(north, Rect2i(0, 0, 256, 64), Vector2i.ZERO)
		var previous := Image.load_from_file("res://lost_echoes/prototype/art/hero-dash-%s.png" % phase)
		if previous != null and previous.get_size() == art.get_size():
			previous.convert(Image.FORMAT_RGBA8); art.convert(Image.FORMAT_RGBA8)
			var unchanged := Rect2i(0, 0 if phase == "stop" else 64, 256, 256 if phase == "stop" else 192)
			print(phase, " other facings unchanged: ", previous.get_region(unchanged).get_data() == art.get_region(unchanged).get_data())
		var result := art.save_png("res://lost_echoes/prototype/art/hero-dash-%s.png" % phase)
		print("Prepare dash ", phase, ": ", error_string(result))
		if result != OK: return result
	return OK
