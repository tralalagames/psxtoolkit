extends PSXHorrorCameras

@export var rail: Path3D
## Room-local Z coordinates of the north and south ends of the playable floor.
@export var floor_depth := Vector2(-6.5, 6.5)
@export var frame_combat_target := false

var base_size: float
var tracked_position: Vector3
var framing_offset: Vector3

func setup(player: Node3D) -> void:
	base_size = fallback.size
	process_physics_priority = 1 # Follow the completed player movement for this tick.
	super.setup(player)

func snap() -> void:
	super.snap()
	tracked_position = actor.position
	framing_offset = Vector3.ZERO
	fallback.size = base_size
	_place_camera()

func _physics_process(delta: float) -> void:
	var player := actor as PSXActionRPGPlayer
	if player == null or player.dead or get_node("/root/PSX").player_locked:
		return
	var follow := 1.0 - exp(-5.5 * delta)
	var reframe := 1.0 - exp(-2.8 * delta)
	tracked_position = tracked_position.lerp(player.position, follow)
	var room := player.get_parent_node_3d()
	var velocity := room.global_basis.inverse() * player.get_real_velocity()
	var offset := Vector3(velocity.x, 0, velocity.z).limit_length(4.4) * 0.16
	var wanted_size := base_size
	if frame_combat_target and is_instance_valid(player.target) and player.target.visible and player.target.current > 0:
		var gap := room.to_local(player.target.global_position) - player.position
		gap.y = 0
		offset += (gap * 0.32).limit_length(1.8)
		wanted_size += smoothstep(3.0, 11.0, gap.length()) * 2.0
	framing_offset = framing_offset.lerp(offset, reframe)
	fallback.size = lerpf(fallback.size, wanted_size, reframe)
	_place_camera()

func _place_camera() -> void:
	if rail == null or rail.curve == null or rail.curve.point_count < 2:
		return
	var progress := clampf(remap(tracked_position.z, floor_depth.x, floor_depth.y, 0, 1), 0, 1)
	var carriage := rail.curve.sample_baked(progress * rail.curve.get_baked_length(), true)
	var room := actor.get_parent_node_3d()
	var eye := rail.to_global(carriage) + room.global_basis.x * tracked_position.x * 0.70
	var focus := Vector3(tracked_position.x * 0.76, tracked_position.y + 0.85, tracked_position.z * 0.75)
	fallback.look_at_from_position(eye, room.to_global(focus + framing_offset), room.global_basis.y.normalized())
