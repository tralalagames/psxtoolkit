@tool
class_name PSXSideWeapon
extends PSXAdventureWeapon
enum Mode { SWORD, GUN }
@export var mode: Mode = Mode.SWORD
@export var cooldown := 0.25
@export var projectile_speed := 260.0
@export_range(1, 7) var projectile_count := 1
@export var spread_degrees := 12.0
@export var tint := Color("f6d28a")
