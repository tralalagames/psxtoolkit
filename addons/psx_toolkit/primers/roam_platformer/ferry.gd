extends AnimatableBody3D
@export var travel := Vector3(7, 0, 0)
@export_range(1, 20) var crossing_seconds := 3.8
var home := Vector3.ZERO
var clock := 0.0

func _ready() -> void:
	home = position

func _physics_process(delta: float) -> void:
	if get_node("/root/PSX").player_locked: return
	clock += delta
	position = home + travel * (0.5 - 0.5 * cos(clock * PI / crossing_seconds))
