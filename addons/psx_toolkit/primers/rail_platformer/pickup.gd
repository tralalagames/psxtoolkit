class_name PSXRailPickup
extends Area3D
@export var item: PSXItem
@export var quantity := 1
@export var state_key: StringName
@export var presentation := false
var taken := false
func _ready() -> void:
	if get_node("/root/PSX").get_flag(state_key): queue_free(); return
	body_entered.connect(collect)
func collect(body: Node) -> void:
	if taken or not body is PSXRailPlayer or get_node("/root/PSX").player_locked: return
	taken = true
	hide()
	if presentation: await body.inventory.award(item, quantity, state_key)
	else: body.inventory.grant(item, quantity)
	get_node("/root/PSX").set_flag(state_key, true)
	queue_free()
