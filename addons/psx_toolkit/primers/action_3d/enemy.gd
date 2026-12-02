extends PSXHorrorEnemy
@export var ranged := true
@export var projectile_speed := 6.0
@export var projectile_scene: PackedScene
var ranged_cooldown := 1.0
func _physics_process(delta: float) -> void:
	if current <= 0 or get_node("/root/PSX").player_locked: return
	var actor := get_tree().get_first_node_in_group("psx_player")
	if actor == null or actor.dead: return
	if not ranged: super._physics_process(delta); return
	var offset: Vector3 = actor.global_position - global_position
	ranged_cooldown -= delta
	if offset.length() > detection_radius or ranged_cooldown > 0: return
	var origin := global_position + Vector3.UP * 1.1
	var target: Vector3 = actor.global_position + Vector3.UP * 0.8
	if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin, target, 1)).is_empty(): return
	rotation.y = atan2(offset.x, offset.z)
	ranged_cooldown = attack_interval
	var shot: Node3D = projectile_scene.instantiate() if projectile_scene != null else preload("res://addons/psx_toolkit/primers/action_3d/projectile.gd").new()
	shot.direction = (target - origin).normalized(); shot.speed = projectile_speed; shot.damage = damage; shot.source = self
	if projectile_scene == null:
		preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd").box(shot, "Bolt", Vector3.ZERO, Vector3.ONE * 0.25, Color("f4bd63"))
	get_parent().add_child(shot); shot.global_position = origin
