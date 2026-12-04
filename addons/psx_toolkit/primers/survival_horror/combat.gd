class_name PSXHorrorCombat
extends PSXAdventureModule
signal fired(hit: Dictionary)
var cooldown := 0.0
var beam: MeshInstance3D
var beam_time := 0.0
func setup(owner_actor: Node) -> void:
	super.setup(owner_actor)
	beam = MeshInstance3D.new()
	beam.mesh = BoxMesh.new()
	var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override = material
	actor.add_child(beam)
	beam.top_level = true
	beam.hide()
func _process(delta: float) -> void:
	beam_time -= delta
	if beam != null and beam_time <= 0: beam.hide()
func weapon() -> PSXHorrorWeapon:
	var item: PSXItem = actor.inventory.equipped(&"weapon")
	return item.behavior as PSXHorrorWeapon if item != null else null
func tick(delta: float, _frame: Dictionary) -> void: cooldown = maxf(0, cooldown - delta)
func fire() -> bool:
	if not can_fire(): return false
	var gun := weapon()
	if gun == null: actor.message.emit("Equip a weapon first."); return false
	if gun.ammunition != &"" and not actor.inventory.consume(gun.ammunition):
		actor.message.emit("No ammunition."); cooldown = 0.3; return false
	cooldown = gun.fire_interval
	var start := muzzle_position()
	var direction: Vector3 = actor.facing.normalized()
	var target: Vector3 = start + direction * gun.range_metres
	if actor.combat_view == PSXHorrorProfile.CombatView.SHOULDER:
		var camera: Camera3D = actor.cameras.shoulder
		var centre: Vector2 = actor.get_viewport().get_visible_rect().size * 0.5
		var origin := camera.project_ray_origin(centre)
		var aim := camera.project_ray_normal(centre)
		var sight := _ray(origin, origin + aim * gun.range_metres)
		target = sight.position if not sight.is_empty() else origin + aim * gun.range_metres
	# A second muzzle ray prevents shooting through nearby cover even if the reticle sees past it.
	var hit := _ray(start, start + (target - start).normalized() * minf(gun.range_metres, start.distance_to(target) + 0.05))
	var end: Vector3 = hit.position if not hit.is_empty() else target
	if not hit.is_empty() and hit.collider.has_method("receive_hit"): hit.collider.receive_hit(gun.damage, actor)
	_shot_effect(start, end, gun.tracer_color, hit)
	fired.emit(hit)
	return true
func muzzle_position() -> Vector3:
	return actor.global_position + Vector3.UP * 1.2
func can_fire() -> bool:
	return enabled and actor.aiming and not actor.dead and not get_node("/root/PSX").player_locked and cooldown <= 0
func _ray(start: Vector3, end: Vector3) -> Dictionary:
	return actor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start, end, 1 | 4, [actor.get_rid()]))
func _shot_effect(start: Vector3, end: Vector3, color: Color, _hit: Dictionary) -> void:
	_tracer(start, end, color)
func _tracer(start: Vector3, end: Vector3, color: Color) -> void:
	if start.distance_to(end) < 0.01: return
	beam.mesh.size = Vector3(0.025, 0.025, start.distance_to(end))
	beam.material_override.albedo_color = color
	beam.global_position = (start + end) * 0.5; beam.look_at(end)
	beam.show(); beam_time = 0.07
