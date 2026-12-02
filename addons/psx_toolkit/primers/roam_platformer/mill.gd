extends PSXHorrorInteraction

@export var bells_required := 2

func activate(actor: Node) -> bool:
	if actor.inventory.count(&"wind_bell") < bells_required:
		actor.message.emit("Find %d wind bells on the island trails." % bells_required)
		return false
	return super.activate(actor)
