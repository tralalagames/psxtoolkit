extends StaticBody3D
@export var progress_flag: StringName
@export var hit_points := 2
var remaining := 2
func _ready() -> void:
	remaining = hit_points
	add_to_group("le_damageable")
	if get_node("/root/PSX").get_flag(progress_flag): _clear()
func receive_hit(amount: int, _source: Node = null) -> void:
	if remaining <= 0: return
	remaining -= amount
	if remaining <= 0:
		get_node("/root/PSX").set_flag(progress_flag, true)
		_clear()
	else:
		var tween := create_tween()
		tween.tween_property(self, "rotation:z", 0.08, 0.06)
		tween.tween_property(self, "rotation:z", 0.0, 0.08)
func _clear() -> void:
	remaining = 0; hide(); collision_layer = 0
	for child in get_children():
		if child is CollisionShape3D: child.set_deferred("disabled", true)

