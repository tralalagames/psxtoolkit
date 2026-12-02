class_name PSXRailCombat
extends PSXAdventureModule
var cooldown := 0.0
var slash_left := 0.0
var struck := {}
var slash: MeshInstance3D
func setup(owner_actor: Node) -> void:
	super.setup(owner_actor)
	slash = MeshInstance3D.new()
	slash.name = "SwordSwing"
	slash.mesh = BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ffdf91")
	slash.material_override = material
	slash.hide()
	actor.add_child(slash)
func tick(delta: float, frame: Dictionary) -> void:
	cooldown = maxf(0, cooldown - delta)
	slash_left = maxf(0, slash_left - delta)
	if slash != null: slash.visible = slash_left > 0
	var item: PSXItem = actor.inventory.equipped(&"weapon")
	if item == null or not item.behavior is PSXSideWeapon: return
	var weapon: PSXSideWeapon = item.behavior
	if cooldown <= 0:
		if weapon.mode == PSXSideWeapon.Mode.GUN and actor.preset.shooting and frame.get("shoot", false):
			cooldown = weapon.cooldown
			for index in weapon.projectile_count:
				var shot := preload("res://addons/psx_toolkit/primers/rail_platformer/projectile.gd").new()
				shot.position = actor.global_position + Vector3.UP * 0.65
				shot.direction = actor.facing.rotated(Vector3.UP, deg_to_rad((index - (weapon.projectile_count - 1) * 0.5) * weapon.spread_degrees))
				shot.speed = weapon.projectile_speed
				shot.damage = weapon.damage
				shot.source = actor
				actor.get_tree().current_scene.add_child(shot)
		elif weapon.mode == PSXSideWeapon.Mode.SWORD and actor.preset.melee and frame.get("attack", false):
			cooldown = weapon.cooldown
			slash_left = 0.18
			struck.clear()
	if slash_left > 0:
		if slash != null:
			slash.show()
			slash.mesh.size = Vector3(0.08, 0.1, weapon.reach)
			var direction: Vector3 = actor.facing.rotated(Vector3.UP, (slash_left / 0.18 - 0.5) * 1.4)
			slash.global_position = actor.global_position + Vector3.UP * 0.65 + direction * weapon.reach * 0.5
			slash.look_at(slash.global_position + direction, Vector3.UP)
		for enemy in actor.get_tree().get_nodes_in_group("rail_enemy"):
			var offset: Vector3 = enemy.global_position - actor.global_position
			if enemy.dead or struck.has(enemy) or offset.length() > weapon.reach or offset.normalized().dot(actor.facing) < 0.1: continue
			var query := PhysicsRayQueryParameters3D.create(actor.global_position + Vector3.UP * 0.6, enemy.global_position + Vector3.UP * 0.5, 1)
			if actor.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				enemy.receive_hit(weapon.damage, actor, "sword")
				struck[enemy] = true
func cancel_action() -> void:
	slash_left = 0
	if slash != null: slash.hide()
	struck.clear()
