extends Node
@export var rpg_profile: PSXRPGProfile
@export var title := "Starwell Hamlet"
func _enter_tree() -> void:
	if rpg_profile != null: get_node("/root/PSX").saves.select_game(rpg_profile.save_profile)
func _ready() -> void:
	var actor := get_node("Player")
	var hud := preload("res://addons/psx_toolkit/primers/turn_based_rpg/field_ui.gd").new()
	hud.name = "PartyMenu"
	hud.actor = actor
	hud.title = title
	add_child(hud)
	var inventory := preload("res://addons/psx_toolkit/primers/turn_based_rpg/inventory_ui.gd").new()
	inventory.actor = actor
	inventory.toggle_action = &"pf_inventory"
	add_child(inventory)
	actor.after_spawn()
