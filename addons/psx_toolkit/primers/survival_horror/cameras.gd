class_name PSXHorrorCameras
extends Node
@export var zones: Array[PSXHorrorCameraZone] = []
@export var fallback: Camera3D
@export var shoulder: Camera3D
var actor: Node3D
var active_zone: PSXHorrorCameraZone
var fixed: Camera3D
var yaw := 0.0
var pitch := 0.0
func setup(player: Node3D) -> void:
	actor = player
	snap()
func snap() -> void:
	select_fixed(true)
	yaw = atan2(actor.facing.x, actor.facing.z)
	pitch = 0
func select_fixed(force := false) -> void:
	if not force and (actor.aiming or get_node("/root/PSX").player_locked): return
	var winner: PSXHorrorCameraZone
	for zone in zones:
		if zone.camera != null and zone.contains(actor.global_position) and (winner == null or zone.priority > winner.priority): winner = zone
	# Keep the active region at an equal-priority seam to avoid flickering.
	if not force and active_zone != null and active_zone.contains(actor.global_position, 0.15) and (winner == null or winner.priority <= active_zone.priority): winner = active_zone
	active_zone = winner
	fixed = winner.camera if winner != null else fallback
	if fixed != null: fixed.make_current()
func begin_aim() -> void:
	yaw = atan2(actor.facing.x, actor.facing.z)
	pitch = 0
	update_shoulder()
func direction() -> Vector3:
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)).normalized()
func look(delta_input: Vector2) -> void:
	yaw -= delta_input.x
	pitch = clampf(pitch - delta_input.y, -deg_to_rad(actor.profile.pitch_limit_degrees), deg_to_rad(actor.profile.pitch_limit_degrees))
func update_shoulder() -> void:
	if actor.combat_view != PSXHorrorProfile.CombatView.SHOULDER: return
	var focus: Vector3 = actor.global_position + Vector3.UP * actor.profile.shoulder_offset.y
	var right := Vector3(-cos(yaw), 0, sin(yaw))
	var desired: Vector3 = focus + right * actor.profile.shoulder_offset.x + direction() * actor.profile.shoulder_offset.z
	var query := PhysicsRayQueryParameters3D.create(focus, desired, 1, [actor.get_rid()])
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(query)
	shoulder.global_position = hit.position + hit.normal * 0.12 if not hit.is_empty() else desired
	shoulder.look_at(shoulder.global_position + direction(), Vector3.UP)
	shoulder.fov = actor.profile.shoulder_fov
	shoulder.make_current()
