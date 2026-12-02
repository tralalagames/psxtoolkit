extends PSXRPGBattle
func setup(owner_actor: Node, definition: PSXRPGEncounter) -> void:
	super.setup(owner_actor, definition)
	set_meta("custom_battle", true)
