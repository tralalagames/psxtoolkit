extends Node3D
@export var horror_profile: PSXHorrorProfile
@export var title := "The silent ward"
func _enter_tree() -> void: get_node("/root/PSX").saves.select_game(horror_profile.save_profile)
func _ready() -> void:
	var hud := preload("res://addons/psx_toolkit/primers/survival_horror/hud.gd").new(); hud.name = "HUD"; hud.actor = $Player; add_child(hud)
	var inventory_ui := preload("res://addons/psx_toolkit/primers/survival_horror/inventory_ui.gd").new(); inventory_ui.name = "InventoryUI"; inventory_ui.actor = $Player; inventory_ui.toggle_action = &"sh_inventory"; add_child(inventory_ui)
	$Player.after_spawn()
