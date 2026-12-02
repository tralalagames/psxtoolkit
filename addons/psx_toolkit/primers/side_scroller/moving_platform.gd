@tool
class_name PSXSideMovingPlatform
extends AnimatableBody2D
@export var travel := Vector2(96, 0)
@export var seconds := 3.0
var origin := Vector2.ZERO
var elapsed := 0.0
func _ready() -> void: origin = position
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	if get_node("/root/PSX").player_locked: return
	elapsed += delta
	position = origin + travel * (0.5 - cos(elapsed * TAU / seconds) * 0.5)
