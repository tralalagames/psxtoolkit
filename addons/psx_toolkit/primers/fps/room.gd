extends "res://addons/psx_toolkit/primers/survival_horror/room.gd"
func _ready() -> void:
	var hud := preload("res://addons/psx_toolkit/primers/fps/hud.gd").new(); hud.name = "HUD"; hud.actor = $Player; add_child(hud)
	if $Player.inventory.show_inventory:
		var bag := preload("res://addons/psx_toolkit/primers/survival_horror/inventory_ui.gd").new(); bag.name = "InventoryUI"; bag.actor = $Player; bag.toggle_action = &"sh_inventory"; add_child(bag)
	$Player.after_spawn()
