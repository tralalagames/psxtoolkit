extends PSXAction3DCombat

func muzzle_position() -> Vector3:
	return actor.global_position + Vector3.UP * (0.70 if actor.crouched else 1.2)
