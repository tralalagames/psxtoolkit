@tool
class_name PSXRailShooterProfile
extends PSXSessionProfile
enum Mode { LIGHT_GUN, FLIGHT }
@export var mode: Mode = Mode.LIGHT_GUN
@export var duration := 35.0
@export var magazine_size := 6
@export var reload_seconds := 1.0
@export var fire_interval := 0.18
@export var damage := 1
@export var aim_speed := 220.0
@export var flight_speed := 160.0
@export var dodge_radius := 30.0
