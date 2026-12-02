@tool
class_name PSXShmupWave
extends Resource
enum Pattern { AIMED, FAN, RING }
@export var at_seconds := 2.0
@export_range(1, 12) var count := 3
@export var interval := 0.8
@export var hit_points := 3
@export var speed := 42.0
@export var pattern: Pattern = Pattern.AIMED
@export var bullet_speed := 85.0
@export var fire_interval := 1.5
@export var score := 100
@export var boss := false
@export var drops_power := false
## Optional scene rooted in a subclass of the default shmup enemy script.
@export var enemy_scene: PackedScene
