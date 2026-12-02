class_name PSXDungeonSpell
extends PSXAdventureItemAction
@export var damage := 25
@export var mana_cost := 6
@export var projectile_speed := 12.0
@export var tint := Color("82c9f0")
@export var cooldown_seconds := 0.65
func use(actor: Node) -> bool:
	return actor.cast_spell(self) if actor is PSXDungeonPlayer else false
