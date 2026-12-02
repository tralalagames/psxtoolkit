extends Node
@export var item: PSXItem
@export_range(1, 99999) var quantity := 1
@export var state_key: StringName
var taken := false
func _ready() -> void:
	if state_key != &"" and get_node("/root/PSX").get_flag(state_key): queue_free(); return
	connect("body_entered", _collect)
func _collect(body: Node) -> void:
	if taken or not body.is_in_group("psx_player") or get_node("/root/PSX").player_locked or item == null: return
	if not body.inventory.grant(item, quantity):
		if body.has_signal("message"): body.message.emit("No room for " + item.display_name + ".")
		return
	taken = true
	if state_key != &"": get_node("/root/PSX").set_flag(state_key, true)
	if body.has_signal("message"): body.message.emit("Found " + item.display_name)
	queue_free()
