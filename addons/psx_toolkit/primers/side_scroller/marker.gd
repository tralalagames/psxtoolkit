@tool
class_name PSXSideMarker
extends Area2D
enum Kind { CHECKPOINT, GOAL, SECRET_GOAL, SAVE, DOOR, HAZARD }
@export var kind: Kind = Kind.CHECKPOINT
@export var target_id: StringName
@export var spawn_id: StringName = &"entry"
@export var required_item: StringName
@export var chapter := "Chapter 1: A new trail"
var active := false
var pending := false
func _ready() -> void:
	if not Engine.is_editor_hint(): body_entered.connect(_touch)
func _process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	if kind != Kind.SAVE: return
	if Input.is_action_just_pressed("pf_interact") or Input.is_action_just_pressed("pf_up"):
		for body in get_overlapping_bodies():
			if body is PSXSidePlayer: get_node("/root/PSX").saves.open_menu(body, chapter)
func _touch(body: Node) -> void:
	if not body is PSXSidePlayer or pending or body.dead: return
	var psx := get_node("/root/PSX")
	if psx.player_locked: return
	var room := get_tree().current_scene
	match kind:
		Kind.CHECKPOINT:
			body.checkpoint = global_position
			active = true
			body.message.emit("Checkpoint lit")
		Kind.HAZARD: body._die()
		Kind.GOAL, Kind.SECRET_GOAL:
			pending = true
			psx.stages.complete(room.world, room.stage_id, kind == Kind.SECRET_GOAL)
		Kind.DOOR:
			if (required_item != &"" and body.inventory.count(required_item) <= 0) or not room.world.connection_open(room.stage_id, target_id, psx):
				body.message.emit("Locked route: find " + str(required_item).replace("_", " "))
				return
			pending = true
			psx.stages.enter(room.world, target_id, spawn_id)
	queue_redraw()
func _draw() -> void:
	var color := Color("91dbaf") if active else Color("dcc78c")
	match kind:
		Kind.CHECKPOINT, Kind.GOAL, Kind.SECRET_GOAL:
			draw_rect(Rect2(-2, -43, 4, 43), Color("b1bec0"))
			draw_colored_polygon(PackedVector2Array([Vector2(2, -43), Vector2(22, -36), Vector2(2, -29)]), Color("bba0eb") if kind == Kind.SECRET_GOAL else color)
		Kind.SAVE:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -31), Vector2(9, -18), Vector2(0, -5), Vector2(-9, -18)]), Color("a1dccf"))
			draw_rect(Rect2(-10, -5, 20, 5), Color("768595"))
		Kind.DOOR:
			draw_rect(Rect2(-10, -48, 20, 48), Color("3c5463"))
			draw_rect(Rect2(-7, -45, 14, 43), Color("93b5ad"), false, 2)
		Kind.HAZARD:
			for x in range(-16, 16, 8): draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 4, -10), Vector2(x + 8, 0)]), Color("d6b7ac"))
