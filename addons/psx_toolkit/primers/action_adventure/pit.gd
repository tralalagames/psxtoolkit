extends Area2D
@export var damage := 1
func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is PSXAdventurePlayer and body.movement.height < 7 and not body.dead:
			body.receive_hit(damage, self, "pit")
			body.global_position = body.checkpoint
			body.movement.height = 0
			body.movement.vertical_speed = 0
