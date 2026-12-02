class_name PSXDungeonEnemy
extends "res://addons/psx_toolkit/primers/action_3d/enemy.gd"
@export var experience := 15
func receive_hit(amount: int, source: Node = null) -> bool:
	var alive := current > 0
	var accepted := super.receive_hit(amount, source)
	if alive and current == 0 and source is PSXDungeonPlayer: source.gain_experience(experience)
	return accepted
