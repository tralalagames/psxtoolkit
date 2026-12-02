@tool
class_name PSXShmupProfile
extends PSXArcadeProfile
@export var vertical := false
@export_range(1, 9) var lives := 3
@export var scroll_speed := 45.0
@export var shot_speed := 280.0
@export var fire_interval := 0.12
@export var shot_damage := 1
@export var bomb_damage := 24
@export var focus_speed_multiplier := 0.45
