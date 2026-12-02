extends PSXAction3DCamera

var focus_target: Node3D

func focus_height() -> float:
	return super.focus_height() - (0.55 if actor.crouched else 0.0)

func track(delta: float) -> void:
	super.track(delta)
	focus_target = null
	if not actor.aiming: return
	var viewport_size := get_viewport().get_visible_rect().size
	var radius: float = viewport_size.y * actor.profile.focus_assist_radius
	var space := actor.get_world_3d().direct_space_state
	for drone in get_tree().get_nodes_in_group("signal_patrol"):
		if drone.current <= 0: continue
		var point: Vector3 = drone.global_position + Vector3.UP * 1.25
		if shoulder.is_position_behind(point): continue
		var error := shoulder.unproject_position(point).distance_to(viewport_size * 0.5)
		if error >= radius: continue
		var ray := PhysicsRayQueryParameters3D.create(shoulder.global_position, point, 1 | 4)
		if space.intersect_ray(ray).get("collider") != drone: continue
		ray.from = actor.combat.muzzle_position()
		if space.intersect_ray(ray).get("collider") != drone: continue
		radius = error
		focus_target = drone
	if focus_target != null:
		shoulder.look_at(focus_target.global_position + Vector3.UP * 1.25)
