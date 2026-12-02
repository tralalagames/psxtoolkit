extends PSXHorrorCombat

func can_fire() -> bool:
	return enabled and cooldown <= 0 and not actor.dead and not get_node("/root/PSX").player_locked
