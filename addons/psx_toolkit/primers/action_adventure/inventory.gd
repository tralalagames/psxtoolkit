class_name PSXAdventureInventory
extends PSXAdventureModule
## Adapter boundary: replace this component to connect a different inventory/save service.
@export var show_inventory := true
@export var layout: PSXInventoryLayout
signal equipped_changed(slot: StringName, item: PSXItem)
@export var starting_items: Array[PSXItem] = []
@export var starting_quantities: Array[int] = []
@export var starter_grant_key: StringName = &"adventure_starter"
var local_counts := {}
var local_catalog := {}
var local_slots := {}
var local_order: Array[StringName] = []
func setup(owner_actor: Node) -> void:
	super.setup(owner_actor)
	var director := get_node_or_null("/root/PSX")
	for item in starting_items: catalog()[item.id] = item
	if director == null or not director.get_flag(starter_grant_key):
		for index in starting_items.size():
			var item := starting_items[index]
			grant(item, starting_quantities[index] if index < starting_quantities.size() else 1)
			var slot := slot_for(item)
			if slot != &"" and not slots().has(slot): equip(slot, item.id)
		if director != null: director.set_flag(starter_grant_key, true)
func catalog() -> Dictionary:
	var director := get_node_or_null("/root/PSX")
	return director.item_catalog if director != null else local_catalog
func slots() -> Dictionary:
	var director := get_node_or_null("/root/PSX")
	return director.equipment_slots if director != null else local_slots
func order() -> Array[StringName]:
	var director := get_node_or_null("/root/PSX")
	return director.ability_order if director != null else local_order
func count(id: StringName) -> int:
	var director := get_node_or_null("/root/PSX")
	return director.item_count(id) if director != null else int(local_counts.get(id, 0))
func grant(item: PSXItem, quantity: int = 1) -> bool:
	if not enabled or item == null or quantity < 1: return false
	catalog()[item.id] = item
	var director := get_node_or_null("/root/PSX")
	if director != null:
		if not director.grant_item(item, quantity): return false
	else: local_counts[item.id] = count(item.id) + quantity
	if slot_for(item) == &"ability" and not order().has(item.id): order().append(item.id)
	return true
func consume(id: StringName, quantity: int = 1) -> bool:
	if not enabled or quantity < 1 or count(id) < quantity: return false
	var director := get_node_or_null("/root/PSX")
	if director != null: return director.consume_item(id, quantity)
	local_counts[id] = count(id) - quantity
	return true
func award(item: PSXItem, quantity: int, key: StringName = &"") -> bool:
	if not enabled: return false
	catalog()[item.id] = item
	var director := get_node_or_null("/root/PSX")
	if director != null: return await director.give_item(item, quantity, key)
	return grant(item, quantity)
static func slot_for(item: PSXItem) -> StringName:
	if item.category == PSXItem.Category.CONSUMABLE and item.behavior is PSXAdventureItemAction: return &"item"
	if item.category != PSXItem.Category.EQUIPMENT: return &""
	match item.equipment_kind:
		PSXItem.EquipmentKind.WEAPON: return &"weapon"
		PSXItem.EquipmentKind.ARMOR: return &"armor"
		PSXItem.EquipmentKind.ABILITY: return &"ability"
	return &""
func equip(slot: StringName, id: StringName) -> bool:
	var item: PSXItem = catalog().get(id)
	if not enabled or item == null or count(id) <= 0 or slot == &"" or slot_for(item) != slot: return false
	if slot == &"weapon" and not item.behavior is PSXAdventureWeapon: return false
	if slot == &"armor" and not item.behavior is PSXAdventureArmor: return false
	if slot in [&"item", &"ability"] and not item.behavior is PSXAdventureItemAction: return false
	slots()[slot] = id
	equipped_changed.emit(slot, item)
	return true
func equipped(slot: StringName) -> PSXItem:
	var id := StringName(slots().get(slot, &""))
	# Keep an exhausted consumable selected, so new stacks refill its quick slot.
	return catalog().get(id) if slot == &"item" or count(id) > 0 else null
func abilities() -> Array[StringName]:
	var result: Array[StringName] = []
	for id in catalog():
		if slot_for(catalog()[id]) == &"ability" and count(id) > 0 and not order().has(id): order().append(id)
	for id in order():
		if count(id) > 0 and catalog().has(id) and slot_for(catalog()[id]) == &"ability": result.append(id)
	return result
func cycle_ability(direction: int) -> bool:
	var choices := abilities()
	if not enabled or choices.is_empty(): return false
	var index := choices.find(StringName(slots().get(&"ability", &"")))
	return equip(&"ability", choices[posmod(index + direction, choices.size())])

