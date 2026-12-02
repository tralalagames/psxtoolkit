class_name PSXAdventureInteractable
extends Node2D
## Signals allow custom puzzle responses without editing the player controller.
signal activated(actor: Node)
enum Kind { SIGN, LEVER, CHEST }
@export var kind: Kind = Kind.SIGN
@export var prompt := "Inspect"
@export_multiline var text := "An old inscription."
@export var state_key: StringName = &""
@export var item: PSXItem
@export var quantity := 1
@export var visual: CanvasItem
var busy := false
func _ready() -> void:
	add_to_group("adv_interactable")
	_update_visual()
func can_interact(_actor: Node) -> bool:
	var director := get_node_or_null("/root/PSX")
	return not busy and not (kind == Kind.CHEST and director != null and director.get_flag(state_key))
func interact(actor: Node) -> void:
	if busy: return
	activated.emit(actor)
	var director := get_node_or_null("/root/PSX")
	match kind:
		Kind.SIGN:
			actor.message.emit(text)
		Kind.LEVER:
			if director != null: director.set_flag(state_key, not director.get_flag(state_key))
			_update_visual()
			actor.message.emit(text)
		Kind.CHEST:
			if item == null: return
			busy = true
			if await actor.inventory.award(item, quantity, state_key):
				if director != null: director.set_flag(state_key, true)
			busy = false
			_update_visual()
func _update_visual() -> void:
	var director := get_node_or_null("/root/PSX")
	if visual != null and director != null:
		visual.modulate = Color("a0e4a9") if director.get_flag(state_key) else Color.WHITE
