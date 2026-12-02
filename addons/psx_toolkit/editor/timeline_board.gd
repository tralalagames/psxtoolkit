@tool
extends Control
signal clip_selected(index: int)
signal timing_changed(index: int, start: float, duration: float)
signal seek_requested(time: float)
var segment: PSXSegment
var selected: int = -1
var playhead: float = 0.0
var pixels_per_second: float = 80.0
var _rects: Array[Rect2] = []
var _lanes: Array[String] = []
var _drag: int = -1
var _resize: bool = false
var _scrubbing: bool = false
var _mouse_start: float
var _new_start: float
var _new_duration: float
const GUTTER = 130.0
const RULER = 28.0
const ROW = 38.0
const COLORS = [Color("548caf"), Color("64a89a"), Color("b99b62"), Color("a284b7"), Color("ba7c73"), Color("d7bd71")]

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = true

func lane(clip: PSXClip) -> String:
	match clip.kind:
		PSXClip.Kind.CAMERA: return "Camera"
		PSXClip.Kind.ACTOR: return "Actor / " + str(clip.target_id)
		PSXClip.Kind.DIALOGUE: return "Dialogue"
		PSXClip.Kind.GIVE_ITEM: return "Items"
	return "Events / flags"

func refresh() -> void:
	_lanes = ["Camera"]
	if segment != null:
		for clip in segment.clips:
			if clip != null and clip.kind == PSXClip.Kind.ACTOR and not _lanes.has(lane(clip)):
				_lanes.append(lane(clip))
	_lanes.append_array(["Dialogue", "Events / flags", "Items"])
	custom_minimum_size = Vector2(maxf(740, GUTTER + (segment.length() + 2 if segment != null else 8) * pixels_per_second), RULER + _lanes.size() * ROW + 6)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("1a2027"))
	var font := get_theme_default_font()
	for row in _lanes.size():
		draw_rect(Rect2(0, RULER + row * ROW, size.x, ROW - 1), Color("20262d") if row % 2 == 0 else Color("1a2027"))
		draw_string(font, Vector2(8, RULER + row * ROW + 24), _lanes[row], HORIZONTAL_ALIGNMENT_LEFT, GUTTER - 16, 12, Color("bdc6d4"))
	for second in range(0, int((size.x - GUTTER) / pixels_per_second) + 1):
		var x := GUTTER + second * pixels_per_second
		draw_line(Vector2(x, RULER), Vector2(x, size.y), Color("39414e"))
		draw_string(font, Vector2(x + 3, 18), "%ds" % second, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("aab7c7"))
	_rects.clear()
	if segment == null:
		return
	for index in segment.clips.size():
		var clip := segment.clips[index]
		if clip == null:
			_rects.append(Rect2())
			continue
		var start := _new_start if _drag == index else clip.start
		var duration := _new_duration if _drag == index else clip.duration
		var instant := clip.kind in [PSXClip.Kind.EVENT, PSXClip.Kind.FLAG, PSXClip.Kind.GIVE_ITEM]
		var rect := Rect2(GUTTER + start * pixels_per_second, RULER + _lanes.find(lane(clip)) * ROW + 4, maxf(18, duration * pixels_per_second) if not instant else 20, ROW - 9)
		_rects.append(rect)
		draw_rect(rect, COLORS[clip.kind].darkened(0.25))
		draw_rect(rect, Color.WHITE if index == selected else COLORS[clip.kind], false, 2)
		if instant:
			draw_string(font, rect.position + Vector2(4, 20), "!", HORIZONTAL_ALIGNMENT_LEFT, 12, 14)
		else:
			draw_string(font, rect.position + Vector2(6, 20), clip.caption(), HORIZONTAL_ALIGNMENT_LEFT, maxf(0, rect.size.x - 18), 12)
			draw_line(rect.end - Vector2(6, 23), rect.end - Vector2(6, 6), Color("dce3ef"), 2)
	var px := GUTTER + playhead * pixels_per_second
	draw_line(Vector2(px, 0), Vector2(px, size.y), Color("8bd9c8"), 2)
	draw_string(font, Vector2(8, 18), "%.2f s" % playhead, HORIZONTAL_ALIGNMENT_LEFT, 115, 12, Color("8bd9c8"))

func _gui_input(event: InputEvent) -> void:
	if segment == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_scrubbing = false
			for index in range(_rects.size() - 1, -1, -1):
				if _rects[index].has_point(event.position):
					selected = index
					_drag = index
					_mouse_start = event.position.x
					_new_start = segment.clips[index].start
					_new_duration = segment.clips[index].duration
					_resize = event.position.x > _rects[index].end.x - 9 and segment.clips[index].kind not in [PSXClip.Kind.EVENT, PSXClip.Kind.FLAG, PSXClip.Kind.GIVE_ITEM]
					clip_selected.emit(index)
					queue_redraw()
					accept_event()
					return
			_scrubbing = true
			seek_requested.emit(maxf(0, (event.position.x - GUTTER) / pixels_per_second))
		elif _drag >= 0:
			var index := _drag
			_drag = -1
			if not is_equal_approx(segment.clips[index].start, _new_start) or not is_equal_approx(segment.clips[index].duration, _new_duration):
				timing_changed.emit(index, _new_start, _new_duration)
			queue_redraw()
		if not event.pressed:
			_scrubbing = false
		accept_event()
	elif event is InputEventMouseMotion and _scrubbing:
		seek_requested.emit(maxf(0, (event.position.x - GUTTER) / pixels_per_second))
		accept_event()
	elif event is InputEventMouseMotion and _drag >= 0:
		var delta: float = (event.position.x - _mouse_start) / pixels_per_second
		if _resize:
			_new_duration = maxf(0.1, snappedf(segment.clips[_drag].duration + delta, 0.1))
		else:
			_new_start = maxf(0, snappedf(segment.clips[_drag].start + delta, 0.1))
		queue_redraw()
		accept_event()

func _get_tooltip(at_position: Vector2) -> String:
	if segment == null: return ""
	for index in _rects.size():
		if _rects[index].has_point(at_position):
			var clip := segment.clips[index]
			return "%s\nStart %.2fs / End %.2fs" % [clip.caption(), clip.start, clip.end_time()]
	return "Drag the ruler to scrub. Drag a clip to retime; drag its right edge to resize."
