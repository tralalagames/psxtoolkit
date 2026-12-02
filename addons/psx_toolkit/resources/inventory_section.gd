@tool
class_name PSXInventorySection
extends Resource
## A draggable region of an inventory canvas. Grid slots are paged display slots.
enum Kind { GRID, DETAILS, EQUIPMENT, COUNTER, PORTRAIT }
enum Filter { ALL, ITEMS, CONSUMABLES, KEY_ITEMS, CURRENCY, WEAPONS, ARMOR, ABILITIES, GEAR }
@export var title := "Items"
@export var kind: Kind = Kind.GRID
@export var filter: Filter = Filter.ITEMS
@export var position := Vector2i(8, 24)
@export_range(1, 96) var slot_count := 12
@export_range(1, 16) var columns := 6
@export_range(12, 96) var cell_size := 22
@export_range(0, 16) var gap := 3
@export var panel_size := Vector2i(140, 110)
@export var equipment_slots: Array[StringName] = [&"weapon", &"armor", &"item", &"ability"]
@export var counter_item: StringName = &"coins"
@export var texture: Texture2D
func extent() -> Vector2i:
	if kind not in [Kind.GRID, Kind.EQUIPMENT]: return panel_size
	var count := slot_count if kind == Kind.GRID else maxi(1, equipment_slots.size())
	var cols := mini(maxi(1, columns), count)
	var rows := ceili(float(count) / cols)
	return Vector2i(8 + cols * cell_size + (cols - 1) * gap, 22 + rows * cell_size + (rows - 1) * gap + (12 if kind == Kind.GRID else 0))
func accepts(item: PSXItem) -> bool:
	match filter:
		Filter.ALL: return true
		Filter.ITEMS: return item.category in [PSXItem.Category.CONSUMABLE, PSXItem.Category.KEY_ITEM]
		Filter.CONSUMABLES: return item.category == PSXItem.Category.CONSUMABLE
		Filter.KEY_ITEMS: return item.category == PSXItem.Category.KEY_ITEM
		Filter.CURRENCY: return item.category == PSXItem.Category.CURRENCY
		Filter.WEAPONS: return item.category == PSXItem.Category.EQUIPMENT and item.equipment_kind == PSXItem.EquipmentKind.WEAPON
		Filter.ARMOR: return item.category == PSXItem.Category.EQUIPMENT and item.equipment_kind == PSXItem.EquipmentKind.ARMOR
		Filter.GEAR: return item.category == PSXItem.Category.EQUIPMENT and item.equipment_kind in [PSXItem.EquipmentKind.WEAPON, PSXItem.EquipmentKind.ARMOR]
		Filter.ABILITIES: return item.category == PSXItem.Category.EQUIPMENT and item.equipment_kind == PSXItem.EquipmentKind.ABILITY
	return false
