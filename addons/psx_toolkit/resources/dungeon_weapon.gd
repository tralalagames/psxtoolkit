@tool
class_name PSXDungeonWeapon
extends PSXFPSWeapon
@export var stamina_cost := 20.0
@export_range(0.1, 1) var hit_cone := 0.65
func _init() -> void:
	magazine_size = 0; ammunition = &""; damage = 18; range_metres = 2.3; fire_interval = 0.55
func _validate_property(property: Dictionary) -> void:
	if property.name in ["ammunition", "automatic", "magazine_size", "reload_seconds", "charged_damage", "charged_reach", "charge_seconds", "reach"]: property.usage &= ~PROPERTY_USAGE_EDITOR
