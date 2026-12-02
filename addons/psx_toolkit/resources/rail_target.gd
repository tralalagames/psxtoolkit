@tool
class_name PSXRailTarget
extends Resource
@export var at_seconds := 2.0
@export var lifetime := 6.0
## Screen fractions; x/y are normalized and z is depth in 3D.
@export var location := Vector3(0.5,0.45,12)
@export var hit_points := 2
@export var score := 100
@export var attack_delay := 3.0
@export var attack_interval := 2.0
@export var civilian := false
@export var boss := false
@export var model: PackedScene
@export var texture: Texture2D
