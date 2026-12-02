@tool
extends Node2D
@export var state_key: StringName
@export var item: PSXItem
@export var quantity := 1
@export var health := 8
var broken := false
func _ready() -> void:
	if Engine.is_editor_hint(): return
	add_to_group("brawler_target"); broken = get_node("/root/PSX").get_flag(state_key); visible = not broken
func available() -> bool: return not broken
func receive_hit(amount: int, actor: Node = null, _knockback := Vector2.ZERO) -> bool:
	if broken: return false
	health -= amount
	if health <= 0:
		if item != null and actor != null: actor.inventory.grant(item, quantity); actor.message.emit("Found " + item.display_name)
		broken = true; hide(); get_node("/root/PSX").set_flag(state_key, true)
	return true
func _draw() -> void:
	draw_rect(Rect2(-12, -20, 24, 20), Color("9e805d")); draw_line(Vector2(-10, -18), Vector2(10, -2), Color("d7ba82"), 2); draw_line(Vector2(-10, -2), Vector2(10, -18), Color("d7ba82"), 2)
