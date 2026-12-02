class_name PSXRPGInventory
extends PSXAdventureInventory
var selected_member := 0
func unequip(slot: StringName) -> bool:
	if slot not in [&"weapon", &"armor"] or not actor.party.members[selected_member].equipment.has(str(slot)): return false
	actor.party.members[selected_member].equipment.erase(str(slot))
	equipped_changed.emit(slot, null)
	return true
func slots() -> Dictionary:
	if actor == null or actor.party.members.is_empty(): return {}
	var result: Dictionary = actor.party.members[selected_member].equipment.duplicate()
	result.merge(get_node("/root/PSX").equipment_slots)
	return result
func equip(slot: StringName, id: StringName) -> bool:
	var item: PSXItem = catalog().get(id)
	if not enabled or item == null or count(id) <= 0 or slot_for(item) != slot: return false
	if slot in [&"weapon", &"armor"]:
		if not item.behavior is PSXRPGGear: return false
		var copies := 0
		for index in actor.party.members.size():
			if index != selected_member and actor.party.members[index].equipment.values().has(str(id)): copies += 1
		if copies >= count(id): return false
		actor.party.members[selected_member].equipment[str(slot)] = str(id)
	elif slot == &"item" and item.behavior is PSXRPGSkill:
		get_node("/root/PSX").equipment_slots[slot] = id
	else: return false
	equipped_changed.emit(slot, item)
	return true
