extends "res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd"
func _ready() -> void:
	super._ready()
	_context()
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(toggle_action) and not event.is_echo() and not screen.visible:
		var menu := actor.get_parent().get_node_or_null("PartyMenu")
		if menu != null and menu.panel.visible: menu.close()
	super._input(event)
	if not screen.visible: return
	if event.is_action_pressed("pf_attack") and not event.is_echo() and view.selected != null:
		var slot := PSXAdventureInventory.slot_for(view.selected)
		if actor.inventory.equipped(slot) == view.selected and actor.inventory.unequip(slot):
			view.rebuild()
			view.focus_first()
		get_viewport().set_input_as_handled()
	if not event.is_echo() and (event.is_action_pressed("pf_previous") or event.is_action_pressed("pf_next")):
		actor.inventory.selected_member = posmod(actor.inventory.selected_member + (-1 if event.is_action_pressed("pf_previous") else 1), actor.party.members.size())
		view.rebuild()
		view.focus_first()
		get_viewport().set_input_as_handled()
	_context()
func _context() -> void:
	_footer.text = "%s: Enter equip / J or X clear | U/O member | Tab close" % actor.party.definition(actor.inventory.selected_member).title
