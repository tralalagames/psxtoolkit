extends "res://addons/psx_toolkit/primers/survival_horror/room.gd"
func _ready() -> void:
	var hud := preload("res://addons/psx_toolkit/primers/action_3d/hud.gd").new(); hud.name = "HUD"; hud.actor = $Player; add_child(hud)
	var inventory_ui := preload("res://addons/psx_toolkit/primers/survival_horror/inventory_ui.gd").new(); inventory_ui.name = "InventoryUI"; inventory_ui.actor = $Player; inventory_ui.toggle_action = &"sh_inventory"; add_child(inventory_ui)
	$Player.after_spawn()
