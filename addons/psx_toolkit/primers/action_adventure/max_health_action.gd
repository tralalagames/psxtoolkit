class_name PSXMaxHealthAction
extends PSXAdventureItemAction
@export_range(1, 99) var increase := 1
func use(actor: Node) -> bool:
	if actor.inventory.count(item_id) <= 0 or actor.health.current <= 0 or actor.health.maximum >= 999: return false
	var amount := mini(increase, 999 - actor.health.maximum)
	actor.health.maximum += amount; actor.health.current += amount
	actor.health.changed.emit(actor.health.current, actor.health.maximum)
	actor.inventory.consume(item_id)
	return true
