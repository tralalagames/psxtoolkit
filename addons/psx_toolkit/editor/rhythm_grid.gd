@tool
extends Control
signal note_edit(lane: int, beat: float, remove: bool)
signal note_move(index: int, lane: int, beat: float)
var chart: PSXRhythmChart
var snap := 0.25
var pixels_per_beat := 32.0
var dragging := -1
var drag_start := Vector2.ZERO
func refresh() -> void:
	if chart == null: return
	custom_minimum_size = Vector2(520,maxf(500,(chart.audio.get_length()*chart.bpm/60+2)*pixels_per_beat if chart.audio != null else 2000)); queue_redraw()
func lane_at(x: float) -> int: return clampi(int((x-54)/((size.x-54)/chart.lanes)),0,chart.lanes-1)
func beat_at(y: float) -> float: return maxf(0,snappedf(y/pixels_per_beat,snap))
func note_at(lane: int, beat: float) -> int:
	for i in chart.notes.size():
		if chart.notes[i].lane == lane and absf(chart.notes[i].beat-beat)<snap*0.5+0.001: return i
	return -1
func _gui_input(event: InputEvent) -> void:
	if chart == null: return
	if event is InputEventMouseButton:
		var lane := lane_at(event.position.x); var beat := beat_at(event.position.y)
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed: note_edit.emit(lane,beat,true); accept_event()
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed: dragging = note_at(lane,beat); drag_start = event.position
			else:
				if dragging >= 0 and event.position.distance_to(drag_start)>4: note_move.emit(dragging,lane,beat)
				elif dragging < 0: note_edit.emit(lane,beat,false)
				dragging = -1
			accept_event()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("151c24"))
	if chart == null: return
	var width := (size.x-54)/chart.lanes; var font := ThemeDB.fallback_font
	for beat in int(size.y/pixels_per_beat)+1:
		var y := beat*pixels_per_beat; draw_line(Vector2(50,y),Vector2(size.x,y),Color("647489") if beat%4==0 else Color("303e51")); draw_string(font,Vector2(5,y+15),str(beat),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("c3cdd9"))
	for lane in chart.lanes+1: draw_line(Vector2(54+lane*width,0),Vector2(54+lane*width,size.y),Color("44546b"))
	for note in chart.notes:
		var at := Vector2(58+note.lane*width,note.beat*pixels_per_beat)
		if note.duration > 0: draw_rect(Rect2(at+Vector2(width*0.25,0),Vector2(width*0.4,note.duration*pixels_per_beat)),Color("41685d"))
		draw_rect(Rect2(at,Vector2(width-8,9)),Color("a8bffc"))
