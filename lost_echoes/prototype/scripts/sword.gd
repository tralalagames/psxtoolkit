extends PSXHorrorCombat
@export_range(0.2, 1.5, 0.01) var swing_seconds := 0.44
@export var arc_degrees := 125.0
var slash: MeshInstance3D
var attack_elapsed := 0.0
var attack_duration := 0.44
var attack_direction := Vector3.FORWARD
var attacking := false
var strike_applied := false
func setup(owner_actor: Node) -> void:
	actor = owner_actor
	slash = MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.94, 0.65, 0.8)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
	for i in 12:
		var a := deg_to_rad(-70.0 + i * 12.0)
		var b := deg_to_rad(-70.0 + (i + 1) * 12.0)
		var points := [Vector3(sin(a), 0.6, cos(a)) * 1.15, Vector3(sin(b), 0.6, cos(b)) * 1.15, Vector3(sin(b), 0.6, cos(b)) * 1.65, Vector3(sin(a), 0.6, cos(a)) * 1.15, Vector3(sin(b), 0.6, cos(b)) * 1.65, Vector3(sin(a), 0.6, cos(a)) * 1.65]
		for point in points: mesh.surface_add_vertex(point)
	mesh.surface_end(); slash.mesh = mesh; actor.add_child(slash); slash.hide()
func _process(_delta: float) -> void: pass
func tick(delta: float, _frame: Dictionary) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if not attacking: return
	attack_elapsed = minf(attack_duration, attack_elapsed + delta)
	# Damage lands as the second sprite frame begins, not during the wind-up.
	if not strike_applied and attack_elapsed >= attack_duration * 0.25:
		strike_applied = true
		_strike()
	if attack_elapsed >= attack_duration:
		attacking = false
	_sync_slash()
func is_attacking() -> bool: return attacking
func animation_frame() -> int:
	return mini(3, int(attack_elapsed / attack_duration * 4.0))
func cancel_action() -> void:
	attacking = false; cooldown = 0.0; attack_elapsed = 0.0
	if slash != null: slash.hide()
func _sync_slash() -> void:
	if slash == null: return
	var phase := attack_elapsed / attack_duration
	slash.visible = attacking and phase >= 0.25 and phase < 0.65
	if slash.visible: slash.rotation.y = atan2(attack_direction.x, attack_direction.z) + (phase - 0.25) * 1.75 - 0.35
func fire() -> bool:
	if actor.dash.is_committed() or actor.jump.is_active(): return false
	if not enabled or attacking or cooldown > 0.0 or actor.dead or actor.paused or not actor.is_on_floor() or get_node("/root/PSX").player_locked: return false
	var item: PSXItem = actor.inventory.equipped(&"weapon")
	if item == null or not item.behavior is PSXAdventureWeapon: return false
	attack_duration = maxf(0.2, swing_seconds)
	cooldown = attack_duration; attack_elapsed = 0.0; attacking = true; strike_applied = false
	attack_direction = actor.cardinal_direction(actor.facing)
	actor.facing = attack_direction; actor.velocity = Vector3.ZERO; actor.moving = false
	_sync_slash()
	return true
func _strike() -> void:
	var item: PSXItem = actor.inventory.equipped(&"weapon")
	if item == null or not item.behavior is PSXAdventureWeapon: return
	var stats := item.behavior as PSXAdventureWeapon
	for target in get_tree().get_nodes_in_group("le_damageable"):
		var offset: Vector3 = target.global_position - actor.global_position
		if absf(offset.y) > 1.6: continue
		offset.y = 0
		if offset.length() > stats.reach or (offset.length() > 0.25 and attack_direction.dot(offset.normalized()) < cos(deg_to_rad(arc_degrees * 0.5))): continue
		var from: Vector3 = actor.global_position + Vector3.UP * 0.7
		var to: Vector3 = target.global_position + Vector3.UP * 0.5
		var block: Dictionary = actor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, [actor.get_rid()]))
		if block.is_empty() or block.collider == target: target.receive_hit(stats.damage, actor)

