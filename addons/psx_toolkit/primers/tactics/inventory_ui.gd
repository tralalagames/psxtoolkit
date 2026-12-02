extends "res://addons/psx_toolkit/primers/turn_based_rpg/inventory_ui.gd"
func _input(event: InputEvent) -> void:
	if actor.get_parent().started and not actor.get_parent().finished: return
	super._input(event)
