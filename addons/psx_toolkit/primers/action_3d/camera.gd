class_name PSXAction3DCamera
extends PSXHorrorCameras
func select_fixed(_force := false) -> void:
	if actor != null: track(0)
func snap() -> void:
	yaw = atan2(actor.facing.x, actor.facing.z); pitch = -0.14
	fixed = shoulder
	track(0)
func begin_aim() -> void: pass
func update_shoulder() -> void: track(0)
func focus_height() -> float:
	return actor.profile.camera_height
func track(delta: float) -> void:
	var profile := actor.profile as PSXAction3DProfile
	var focus := actor.global_position + Vector3.UP * focus_height()
	var right := Vector3(-cos(yaw), 0, sin(yaw))
	var distance := profile.focused_distance if actor.aiming else profile.camera_distance
	var desired := focus + right * 0.55 - direction() * distance
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(focus, desired, 1, [actor.get_rid()]))
	if not hit.is_empty(): desired = hit.position + hit.normal * 0.15
	var position := desired if delta <= 0 or not hit.is_empty() else shoulder.global_position.lerp(desired, 1.0 - exp(-profile.camera_smoothing * delta))
	# Check the smoothed position too: fast movement must not drag the camera through cover.
	hit = actor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(focus, position, 1, [actor.get_rid()]))
	shoulder.global_position = hit.position + hit.normal * 0.15 if not hit.is_empty() else position
	shoulder.look_at(shoulder.global_position + direction(), Vector3.UP)
	shoulder.fov = profile.shoulder_fov - (8 if actor.aiming else 0)
	shoulder.make_current()
