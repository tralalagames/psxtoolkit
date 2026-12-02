class_name PSXAdventureEquipment
extends PSXAdventureModule
signal used(action: PSXAdventureItemAction)
@export var use_cooldown := 0.3
var cooldown := 0.0
var ability_cooldowns := {}
func tick(delta: float, _frame: Dictionary) -> void:
	cooldown = maxf(0, cooldown - delta)
	for id in ability_cooldowns: ability_cooldowns[id] = maxf(0, float(ability_cooldowns[id]) - delta)
func use() -> bool:
	var item: PSXItem = actor.inventory.equipped(&"item")
	if not enabled or item == null or cooldown > 0: return false
	if item.behavior is PSXAdventureItemAction and item.behavior.use(actor):
		cooldown = use_cooldown
		used.emit(item.behavior)
		return true
	return false
func use_ability() -> bool:
	var item: PSXItem = actor.inventory.equipped(&"ability")
	if not enabled or item == null or float(ability_cooldowns.get(item.id, 0)) > 0: return false
	if item.behavior is PSXAdventureItemAction and item.behavior.use(actor):
		ability_cooldowns[item.id] = item.behavior.cooldown_seconds if item.behavior is PSXAdventureProjectileAction else use_cooldown
		used.emit(item.behavior)
		return true
	return false
