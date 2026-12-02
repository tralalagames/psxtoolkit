@tool
extends Node2D
@export var world: PSXStageWorld
var title := "Stage map"
var selected: StringName
var travelling := false
var hero: PSXSidePlayer
var caption: Label
func _enter_tree() -> void:
	if not Engine.is_editor_hint() and world != null: get_node("/root/PSX").saves.select_game(world.save_profile)
func _ready() -> void:
	if Engine.is_editor_hint(): queue_redraw(); return
	title = world.title
	hero = get_node("Player")
	selected = world.selected(get_node("/root/PSX"))
	select_node(selected)
	var layer := CanvasLayer.new()
	add_child(layer)
	caption = Label.new()
	caption.position = Vector2(12, 8)
	caption.size = Vector2(402, 42)
	caption.add_theme_font_size_override("font_size", 11)
	layer.add_child(caption)
	var hint := Label.new()
	hint.position = Vector2(12, 215)
	hint.text = "D-pad / WASD: travel   A / Space: enter   Camp: save / load"
	hint.add_theme_font_size_override("font_size", 9)
	layer.add_child(hint)
func select_node(id: StringName) -> void:
	selected = id if world.node(id) != null else world.start
	world.select(selected, get_node("/root/PSX"))
	if hero != null: hero.position = world.node(selected).position + Vector2(0, -5)
	queue_redraw()
func _process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	var psx := get_node("/root/PSX")
	caption.text = world.title.to_upper() + "\n" + world.node(selected).title + ("  [CLEARED]" if psx.get_flag(world.flag(selected)) else "")
	if travelling or psx.player_locked: return
	if Input.is_action_just_pressed("pf_jump") or Input.is_action_just_pressed("pf_interact"):
		if world.node(selected).save_point: psx.saves.open_menu(hero, world.title + ": Trail camp")
		else: psx.stages.enter(world, selected)
		return
	for pair in [["pf_left", Vector2.LEFT], ["pf_right", Vector2.RIGHT], ["pf_up", Vector2.UP], ["pf_down", Vector2.DOWN]]:
		if Input.is_action_just_pressed(pair[0]): travel(pair[1]); break
func travel(direction: Vector2) -> bool:
	if travelling: return false
	var psx := get_node("/root/PSX")
	var target: PSXStageNode
	var best := 0.3
	for route in world.routes:
		var id := route.to if route.from == selected else (route.from if route.to == selected else &"")
		if id == &"" or not world.route_open(route, psx): continue
		var next := world.node(id)
		if not world.allowed(next.required_flags, psx): continue
		var score := direction.dot((next.position - world.node(selected).position).normalized())
		if score > best: best = score; target = next
	if target == null: return false
	travelling = true
	var tween := create_tween()
	tween.tween_property(hero, "position", target.position + Vector2(0, -5), 0.25)
	await tween.finished
	select_node(target.id)
	travelling = false
	return true
func _draw() -> void:
	draw_rect(Rect2(0, 0, 426, 240), Color("182f42"))
	draw_colored_polygon(PackedVector2Array([Vector2(12, 196), Vector2(28, 85), Vector2(95, 55), Vector2(182, 52), Vector2(270, 65), Vector2(390, 45), Vector2(411, 157), Vector2(361, 203), Vector2(211, 188), Vector2(117, 210)]), Color("466f5b"))
	for x in range(35, 405, 43):
		draw_circle(Vector2(x, 100 + sin(x) * 37), 16, Color("355b50"))
	if world == null: return
	var psx := get_node_or_null("/root/PSX")
	for route in world.routes:
		var open := psx == null or world.route_open(route, psx)
		if not open and route.hidden_until_unlocked: continue
		var a := world.node(route.from)
		var b := world.node(route.to)
		if a == null or b == null: continue
		draw_line(a.position, b.position, Color("d7c391") if open else Color("4c6664"), 5)
	for entry in world.nodes:
		var unlocked := psx == null or world.allowed(entry.required_flags, psx)
		var clear: bool = psx != null and psx.get_flag(world.flag(entry.id))
		draw_circle(entry.position, 9, Color("efcd83") if entry.save_point else (Color("98dfb7") if clear else Color("dae3cb") if unlocked else Color("455360")))
		draw_circle(entry.position, 4, Color("344558"))
		if entry.id == selected: draw_arc(entry.position, 13, 0, TAU, 20, Color("f7e7a9"), 1)
