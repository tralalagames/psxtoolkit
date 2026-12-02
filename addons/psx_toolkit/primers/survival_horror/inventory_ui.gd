extends "res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd"
func _input(event: InputEvent) -> void:
	if actor.dead: return
	if event.is_action_pressed(toggle_action) and not screen.visible and not get_node("/root/PSX").player_locked:
		actor.prepare_save_menu()
	super._input(event)
	if screen.visible: _footer.text = "Enter/A: equip  L/B: use selected heal  Tab/Select: close  %d/%d slots" % [actor.inventory.used_slots(), actor.profile.inventory_capacity]
	if screen.visible and event.is_action_pressed("sh_item") and view.selected != null:
		var item: PSXItem = view.selected
		if item.behavior is PSXAdventureItemAction and item.behavior.use(actor): view.rebuild(); view.focus_first()
		get_viewport().set_input_as_handled()
