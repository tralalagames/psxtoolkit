@tool
class_name PSXHorrorWeapon
extends PSXAdventureWeapon
## Replace Combat on the player to implement projectiles or other firing rules.
@export var ammunition: StringName = &"handgun_ammo"
@export_range(0.05, 3) var fire_interval := 0.35
@export_range(1, 100) var range_metres := 35.0
@export var automatic := false
@export var tracer_color := Color("ffe6aa")
