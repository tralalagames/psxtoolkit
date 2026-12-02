class_name PSXAction3DCombat
extends PSXHorrorCombat
func can_fire() -> bool:
	return enabled and not actor.dead and not actor.paused and not get_node("/root/PSX").player_locked and cooldown <= 0
