@tool
extends Control
signal selected(entry: PSXStageNode)
signal moved(entry: PSXStageNode, previous: Vector2i, next: Vector2i)
var world: PSXStageWorld
var chosen: PSXStageNode
var dragging := false
var start := Vector2.ZERO
var previous := Vector2i.ZERO
const CELL := 28.0
const ORIGIN := Vector2(112, 112)
func _ready() -> void: custom_minimum_size = Vector2(1100, 700); mouse_filter = Control.MOUSE_FILTER_STOP
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("151b21"))
	for x in range(0, int(size.x), int(CELL)): draw_line(Vector2(x, 0), Vector2(x, size.y), Color("2e3743"))
	for y in range(0, int(size.y), int(CELL)): draw_line(Vector2(0, y), Vector2(size.x, y), Color("2e3743"))
	if world == null: return
	for entry in world.nodes:
		var rect := Rect2(ORIGIN + Vector2(entry.map_position) * CELL, Vector2(entry.map_rect().size) * CELL)
		draw_rect(rect, entry.map_color); draw_rect(rect, Color("8bd9c8") if entry == chosen else Color("c2d3ed"), false, 2)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(5, 18), entry.title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 10, 12)
	for route in world.routes:
		var a := world.node(route.from); var b := world.node(route.to)
		if a == null or b == null: continue
		var points: PackedVector2Array = preload("res://addons/psx_toolkit/primers/side_scroller/minimap.gd").doorway(a.map_rect(), b.map_rect())
		if not points.is_empty(): draw_line(ORIGIN + points[0] * CELL, ORIGIN + points[1] * CELL, Color("90d4bc"), 5)
func _gui_input(event: InputEvent) -> void:
	if world == null: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for entry in world.nodes:
				if Rect2(ORIGIN + Vector2(entry.map_position) * CELL, Vector2(entry.map_rect().size) * CELL).has_point(event.position): chosen = entry; previous = entry.map_position; start = event.position; dragging = true; selected.emit(entry); queue_redraw(); break
		elif dragging:
			dragging = false; moved.emit(chosen, previous, chosen.map_position)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		chosen.map_position = previous + Vector2i(((event.position - start) / CELL).round()); queue_redraw(); accept_event()
