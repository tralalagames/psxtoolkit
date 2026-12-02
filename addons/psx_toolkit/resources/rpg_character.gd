@tool
class_name PSXRPGCharacter
extends Resource
@export var id: StringName
@export var title := "Party member"
@export var role := "Adventurer"
@export_range(1, 250) var health := 32
@export_range(0, 99) var mana := 12
@export_range(1, 99) var attack := 8
@export_range(0, 99) var defense := 3
@export_range(1, 99) var magic := 8
@export_range(1, 99) var speed := 7
@export var health_growth := 6
@export var mana_growth := 3
@export var attack_growth := 2
@export var defense_growth := 1
@export var magic_growth := 2
@export var speed_growth := 1
@export var skills: Array[PSXRPGSkill] = []
@export var weapon_id: StringName
@export var armor_id: StringName
@export var color := Color("70bfa0")
@export var sprite: Texture2D
@export var model: PackedScene
@export var monster := false
@export var weakness: StringName
func stats(level: int) -> Dictionary:
	var gain := maxi(0, level - 1)
	return {"hp": mini(999, health + health_growth * gain), "mp": mini(999, mana + mana_growth * gain),
		"attack": attack + attack_growth * gain, "defense": defense + defense_growth * gain,
		"magic": magic + magic_growth * gain, "speed": speed + speed_growth * gain}
