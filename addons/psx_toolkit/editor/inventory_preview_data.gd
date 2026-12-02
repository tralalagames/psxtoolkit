@tool
extends RefCounted
var definitions := {}
var quantities := {}
var loadout := {}
func _init() -> void:
	var items := preload("res://addons/psx_toolkit/editor/adventure_builder.gd")._items()
	for item in items:
		definitions[item.id] = item
		quantities[item.id] = 12 if item.category == PSXItem.Category.CONSUMABLE else 1
	quantities[&"coins"] = 125
	loadout = {&"weapon": &"sword", &"armor": &"tunic", &"item": &"herb", &"ability": &"spark"}
func catalog() -> Dictionary: return definitions
func count(id: StringName) -> int: return int(quantities.get(id, 0))
func equipped(slot: StringName) -> PSXItem: return definitions.get(loadout.get(slot, &""))
