@tool
class_name PSXSidePickup
extends Area2D
@export var item: PSXItem
@export var quantity := 1
@export var state_key: StringName
@export var presentation := false
@export var auto_equip: StringName
var taken := false
func _ready() -> void:
	if Engine.is_editor_hint(): return
	if state_key != &"" and get_node("/root/PSX").get_flag(state_key): queue_free(); return
	body_entered.connect(_collect)
func _collect(body: Node) -> void:
	if taken or not body is PSXSidePlayer or get_node("/root/PSX").player_locked: return
	taken = true
	hide()
	var psx := get_node("/root/PSX")
	if presentation: await body.inventory.award(item, quantity, state_key)
	else: body.inventory.grant(item, quantity)
	if state_key != &"": psx.set_flag(state_key, true)
	if is_instance_valid(body) and auto_equip != &"": body.inventory.equip(auto_equip, item.id)
	queue_free()
func _draw() -> void:
	if item != null and item.icon != null: draw_texture_rect(item.icon, Rect2(-7, -10, 14, 17), false)
	else:
		draw_circle(Vector2.ZERO, 5, Color("f2cf72"))
		draw_line(Vector2(-1, -3), Vector2(-1, 3), Color("fff0ac"), 2)
