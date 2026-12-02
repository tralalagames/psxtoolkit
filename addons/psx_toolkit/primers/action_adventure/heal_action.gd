class_name PSXAdventureHealAction
extends PSXAdventureItemAction
@export var healing := 4
func use(actor: Node) -> bool:
	if actor.inventory.count(item_id) <= 0:
		actor.message.emit("No " + title.to_lower() + " left.")
		return false
	if not actor.health.heal(healing):
		actor.message.emit("Health is already full.")
		return false
	actor.inventory.consume(item_id)
	actor.message.emit("Used " + title.to_lower() + ".")
	return true

