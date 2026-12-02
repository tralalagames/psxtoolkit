class_name PSXHorrorInventory
extends PSXAdventureInventory
@export var profile: PSXHorrorProfile
func used_slots() -> int:
	var used := 0
	for id in catalog():
		if count(id) > 0: used += 1
	return used
func can_accept(item: PSXItem, quantity: int) -> bool:
	return enabled and item != null and quantity > 0 and count(item.id) + quantity <= profile.limit(item.id) and (count(item.id) > 0 or used_slots() < profile.inventory_capacity)
func grant(item: PSXItem, quantity := 1) -> bool:
	if not can_accept(item, quantity): return false
	return super.grant(item, quantity)
func equip(slot: StringName, id: StringName) -> bool:
	return super.equip(slot, id)
func storage() -> Dictionary:
	var psx := get_node("/root/PSX")
	if not psx.game_state.has("horror"): psx.game_state.horror = {}
	if not psx.game_state.horror.has("storage"): psx.game_state.horror.storage = {}
	return psx.game_state.horror.storage
func deposit(id: StringName) -> bool:
	var quantity := count(id)
	if quantity <= 0: return false
	if not consume(id, quantity): return false
	storage()[str(id)] = int(storage().get(str(id), 0)) + quantity
	for slot in slots().keys():
		if slots()[slot] == id: slots().erase(slot)
	return true
func withdraw(id: StringName) -> bool:
	var stored := int(storage().get(str(id), 0))
	var quantity := mini(stored, profile.limit(id) - count(id))
	if quantity <= 0 or not catalog().has(id) or not grant(catalog()[id], quantity): return false
	storage()[str(id)] = stored - quantity
	return true
