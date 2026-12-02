extends PSXHorrorInteraction
@export var currency: StringName = &"shards"
@export var price := 20
func activate(actor: Node) -> bool:
	if actor.inventory.count(currency) < price: actor.message.emit("Requires %d shards." % price); return false
	if not super.activate(actor): return false
	actor.inventory.consume(currency, price)
	actor.inventory.equip(&"weapon", item.id)
	actor.message.emit("Upgraded: " + item.display_name)
	return true
