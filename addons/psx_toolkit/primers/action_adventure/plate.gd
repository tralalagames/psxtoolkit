class_name PSXAdventurePlate
extends Node2D
signal pressed_changed(pressed: bool)
@export var state_key: StringName = &"adventure_plate"
@export var radius := 13.0
@export var visual: CanvasItem
var pressed := false
func _ready() -> void:
	add_to_group("adv_plate")
func _physics_process(_delta: float) -> void:
	refresh()
func refresh() -> void:
	var next := false
	for body in get_tree().get_nodes_in_group("adv_weight"):
		if body.has_method("puzzle_weight") and body.puzzle_weight() and global_position.distance_to(body.global_position) <= radius:
			next = true
			break
	var director := get_node_or_null("/root/PSX")
	if next == pressed and (director == null or director.get_flag(state_key) == next): return
	pressed = next
	if director != null: director.set_flag(state_key, pressed)
	if visual != null: visual.modulate = Color("9ff2bd") if pressed else Color.WHITE
	pressed_changed.emit(pressed)
