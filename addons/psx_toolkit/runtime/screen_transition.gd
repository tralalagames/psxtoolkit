extends CanvasLayer
## The covered barrier is the only safe point for changing rooms/cameras.
signal phase_changed(phase: StringName)
var covered := false
var busy := false
var _black: ColorRect
var _image: TextureRect
var _pieces: Node2D
var _shards: Array[Dictionary] = []
var _snapshot: Texture2D

func _ready() -> void:
	layer = 200
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_image = TextureRect.new()
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_image)
	_pieces = Node2D.new()
	add_child(_pieces)
	clear()

func clear() -> void:
	_black.hide()
	_image.hide()
	_image.texture = null
	_snapshot = null
	for child in _pieces.get_children():
		child.free()
	_shards.clear()
	covered = false
	busy = false

func cover(profile: PSXTransition) -> void:
	busy = true
	phase_changed.emit(&"covering")
	if profile.style != PSXTransition.Style.FADE and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_snapshot = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	if profile.style == PSXTransition.Style.DISSOLVE and _snapshot != null:
		_image.texture = _snapshot
		_image.modulate.a = 1
		_image.show()
	elif profile.style == PSXTransition.Style.SHATTER and _snapshot != null:
		_black.modulate.a = 1
		_black.show()
		_build_shards(profile)
		await _animate(profile.duration * 0.7, _shatter)
		_pieces.hide()
	else:
		_black.modulate.a = 0
		_black.show()
		await _animate(profile.duration * 0.5, func(t): _black.modulate.a = t)
	covered = true
	phase_changed.emit(&"covered")

func reveal(profile: PSXTransition) -> void:
	phase_changed.emit(&"revealing")
	if profile.style == PSXTransition.Style.DISSOLVE and _snapshot != null:
		await _animate(profile.duration, func(t): _image.modulate.a = 1.0 - t)
	else:
		await _animate(profile.duration * (0.3 if profile.style == PSXTransition.Style.SHATTER and _snapshot != null else 0.5), func(t): _black.modulate.a = 1.0 - t)
	clear()
	phase_changed.emit(&"finished")

func _animate(seconds: float, update: Callable) -> void:
	var elapsed := 0.0
	update.call(0.0)
	while elapsed < seconds:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		update.call(minf(elapsed / maxf(seconds, 0.001), 1))
	update.call(1.0)

func _build_shards(profile: PSXTransition) -> void:
	_pieces.show()
	var size := get_viewport().get_visible_rect().size
	var columns := clampi(profile.shard_columns, 3, 16)
	var rows := maxi(3, roundi(columns * size.y / size.x))
	var rng := RandomNumberGenerator.new()
	rng.seed = profile.random_seed
	var points: Array[Vector2] = []
	for y in range(rows + 1):
		for x in range(columns + 1):
			var point := Vector2(x * size.x / columns, y * size.y / rows)
			if x > 0 and x < columns: point.x += rng.randf_range(-0.3, 0.3) * size.x / columns
			if y > 0 and y < rows: point.y += rng.randf_range(-0.3, 0.3) * size.y / rows
			points.append(point)
	for y in rows:
		for x in columns:
			var a := y * (columns + 1) + x
			for indices in [[a, a + 1, a + columns + 1], [a + 1, a + columns + 2, a + columns + 1]]:
				var vertices := PackedVector2Array([points[indices[0]], points[indices[1]], points[indices[2]]])
				var center := (vertices[0] + vertices[1] + vertices[2]) / 3
				var polygon := Polygon2D.new()
				polygon.position = center
				polygon.polygon = PackedVector2Array([vertices[0] - center, vertices[1] - center, vertices[2] - center])
				polygon.uv = vertices
				polygon.texture = _snapshot
				_pieces.add_child(polygon)
				var line := Line2D.new()
				line.points = PackedVector2Array([vertices[0] - center, vertices[1] - center, vertices[2] - center, vertices[0] - center])
				line.width = 1
				line.default_color = Color(0.03, 0.03, 0.05, 0)
				polygon.add_child(line)
				_shards.append({"node": polygon, "line": line, "origin": center, "drift": rng.randf_range(-100, 100), "spin": rng.randf_range(-3, 3), "delay": rng.randf_range(0, 0.18), "height": size.y})

func _shatter(t: float) -> void:
	for shard in _shards:
		var node: Polygon2D = shard.node
		shard.line.default_color.a = minf(t * 7, 1)
		var fall := clampf((t - 0.2 - shard.delay) / (0.8 - shard.delay), 0, 1)
		node.position = shard.origin + Vector2(shard.drift * fall, (shard.height * 2 + 100) * fall * fall)
		node.rotation = shard.spin * fall
