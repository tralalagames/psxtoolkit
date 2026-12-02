class_name PSXAdventureGate
extends StaticBody2D
signal opened()
@export var required_flags: Array[StringName] = []
@export var required_item: StringName = &""
@export var solved_key: StringName = &"adventure_gate"
@export var latch_open := true
@export var visual: CanvasItem
@export var collision: CollisionShape2D
var is_open := false
func _ready() -> void:
	add_to_group("adv_gate")
func _physics_process(_delta: float) -> void:
	refresh()
func refresh() -> void:
	var director := get_node_or_null("/root/PSX")
	if director == null: return
	var satisfied := true
	for flag in required_flags: satisfied = satisfied and director.get_flag(flag)
	if required_item != &"":
		var player := get_tree().get_first_node_in_group("psx_player")
		satisfied = satisfied and player != null and player.get("inventory") != null and player.inventory.count(required_item) > 0
	if latch_open and director.get_flag(solved_key): satisfied = true
	if satisfied == is_open: return
	is_open = satisfied
	collision.set_deferred("disabled", is_open)
	visual.visible = not is_open
	director.set_flag(solved_key, is_open)
	if is_open: opened.emit()
