@tool
extends Control
var room: Node
var world: PSXStageWorld
var preview := false
var expanded := false
func _ready() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(_delta: float) -> void:
	if visible: queue_redraw()
func definition() -> PSXStageWorld: return world if world != null else (room.world if room != null else null)
func revealed(entry: PSXStageNode) -> bool:
	return preview or (room != null and get_node("/root/PSX").get_flag(definition().flag(entry.id, "visited")))
func visible_rooms() -> Array[PSXStageNode]:
	var result: Array[PSXStageNode] = []
	if definition() != null:
		for entry in definition().nodes:
			if revealed(entry): result.append(entry)
	return result
static func doorway(a: Rect2i, b: Rect2i) -> PackedVector2Array:
	if a.end.x == b.position.x or b.end.x == a.position.x:
		var top := maxi(a.position.y, b.position.y); var bottom := mini(a.end.y, b.end.y)
		if bottom > top:
			var x := a.end.x if a.end.x == b.position.x else a.position.x
			var y := (top + bottom) * 0.5
			return PackedVector2Array([Vector2(x, y - 0.3), Vector2(x, y + 0.3)])
	if a.end.y == b.position.y or b.end.y == a.position.y:
		var left := maxi(a.position.x, b.position.x); var right := mini(a.end.x, b.end.x)
		if right > left:
			var y := a.end.y if a.end.y == b.position.y else a.position.y
			var x := (left + right) * 0.5
			return PackedVector2Array([Vector2(x - 0.3, y), Vector2(x + 0.3, y)])
	return PackedVector2Array()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("10162b"))
	var data := definition()
	if data == null: return
	if not data.exploration:
		if room == null: return
		var ratio: float = (size.x - 8) / room.stage_width
		for solid in room.get_node("Terrain").get_children():
			if solid is StaticBody2D: draw_rect(Rect2(Vector2(4 + solid.position.x * ratio, size.y * 0.7), Vector2(9, 3)), Color("6c9988"))
		draw_circle(Vector2(4 + room.get_node("Player").position.x * ratio, size.y * 0.5), 2, Color("efcc86"))
		return
	var entries := visible_rooms()
	if entries.is_empty(): return
	var bounds := entries[0].map_rect()
	for entry in entries: bounds = bounds.merge(entry.map_rect())
	var cell := clampf(minf((size.x - 30) / bounds.size.x, (size.y - 30) / bounds.size.y), 0.25, 20)
	var origin := (size - Vector2(bounds.size) * cell) * 0.5 - Vector2(bounds.position) * cell
	for entry in entries:
		var rect := Rect2(Vector2(entry.map_position) * cell + origin, Vector2(entry.map_rect().size) * cell)
		draw_rect(rect, entry.map_color)
		for x in range(1, entry.map_rect().size.x): draw_line(rect.position + Vector2(x * cell, 0), rect.position + Vector2(x * cell, rect.size.y), entry.map_color.lightened(0.13))
		for y in range(1, entry.map_rect().size.y): draw_line(rect.position + Vector2(0, y * cell), rect.position + Vector2(rect.size.x, y * cell), entry.map_color.lightened(0.13))
		draw_rect(rect, Color("c2d3ed"), false, 1)
		if entry.map_save_room: draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2.ONE * maxf(2, cell - 4)), Color("c9758b"))
	for route in data.routes:
		var a := data.node(route.from); var b := data.node(route.to)
		if a == null or b == null or not revealed(a) or not revealed(b): continue
		var points := doorway(a.map_rect(), b.map_rect())
		if points.is_empty(): continue
		var open := preview or data.route_open(route, get_node("/root/PSX"))
		draw_line(origin + points[0] * cell, origin + points[1] * cell, Color("426bb4") if open else Color("d99d64"), 3)
	if not preview and room != null:
		var entry := data.node(room.stage_id)
		if entry != null:
			var hero: Node2D = room.get_node("Player")
			var local := Vector2(clampf(hero.position.x / room.stage_width, 0, 0.999), clampf(hero.position.y / 240.0, 0, 0.999))
			var at := Vector2(entry.map_position) + Vector2(Vector2i(local * Vector2(entry.map_size))) + Vector2.ONE * 0.5
			draw_rect(Rect2(origin + at * cell - Vector2.ONE * cell * 0.3, Vector2.ONE * cell * 0.6), Color("f3db83"))
