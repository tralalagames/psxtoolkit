class_name PSXAdventureModule
extends Node
## Replace a component by extending its class or this contract in your own script.
@export var enabled := true
var actor
func setup(owner_actor: Node) -> void:
	actor = owner_actor
func tick(_delta: float, _frame: Dictionary) -> void:
	pass
func cancel_action() -> void:
	pass

