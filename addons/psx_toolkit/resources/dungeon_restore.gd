class_name PSXDungeonRestore
extends PSXAdventureItemAction
@export var amount := 15
func use(actor: Node) -> bool:
	if not actor is PSXDungeonPlayer or actor.dead or actor.state().mana >= actor.maximum_mana() or actor.inventory.count(item_id) <= 0: return false
	actor.state().mana = mini(actor.maximum_mana(), int(actor.state().mana) + amount)
	return actor.inventory.consume(item_id)
