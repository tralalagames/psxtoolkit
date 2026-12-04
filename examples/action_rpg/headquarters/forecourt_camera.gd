extends PSXHorrorCameras

# A consistent screen axis keeps strafing predictable. Dolly back only as far as
# necessary to fit heads and feet inside the clear area between the HUD bars.
const EYE := Vector3(.18, .54, 1.0)
const CLOSE_DISTANCE := 3.8
var focus: Vector3
var distance := CLOSE_DISTANCE

func snap() -> void:
	super.snap()
	process_physics_priority = 2
	_frame(0, true)

func _physics_process(delta: float) -> void:
	if actor != null and not actor.dead and not get_node("/root/PSX").player_locked:
		_frame(delta, false)

func _frame(delta: float, snap_now: bool) -> void:
	var hero := actor.global_position + Vector3.UP * .89
	var points: Array[Vector3] = [hero]
	var centre := hero
	for enemy in [actor.get_parent().get_node("Prone"), actor.get_parent().get_node("Supine")]:
		if enemy.visible and (enemy.current > 0 or enemy.is_physics_processing()):
			var point: Vector3 = enemy.global_position + Vector3.UP * .91
			points.append(point)
			centre += point
	centre /= points.size()
	var desired := hero.lerp(centre, .72)
	focus = desired if snap_now else focus.lerp(desired, 1 - exp(-5 * delta))
	var basis := Basis.looking_at(-EYE.normalized(), Vector3.UP)
	var view := fallback.get_viewport().get_visible_rect().size
	var half_height := tan(deg_to_rad(fallback.fov * .5))
	var half_width := half_height * view.aspect()
	var required := CLOSE_DISTANCE
	for point in points:
		# Include the wider prone silhouettes and the standing attack reach.
		for elevation in [-.94, 1.02]:
			var local: Vector3 = basis.inverse() * (point + Vector3.UP * elevation - focus)
			required = maxf(required, local.z + (absf(local.x) + .62) / (half_width * .92))
			required = maxf(required, local.z + absf(local.y) / (half_height * .74))
	if snap_now or required > distance: distance = required
	else: distance = lerpf(distance, required, 1 - exp(-3.1 * delta))
	fallback.global_transform = Transform3D(basis, focus + basis.z * distance)
