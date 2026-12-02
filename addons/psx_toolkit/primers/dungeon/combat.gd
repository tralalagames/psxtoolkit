class_name PSXDungeonCombat
extends PSXFPSCombat
func fire() -> bool:
	if not can_fire() or actor.aiming: return false
	var blade := weapon() as PSXDungeonWeapon
	if blade == null: actor.message.emit("Equip a melee weapon"); return false
	if actor.state().stamina < blade.stamina_cost: actor.message.emit("Not enough stamina"); return false
	actor.state().stamina -= blade.stamina_cost; actor.regen_wait = actor.profile.regeneration_delay; cooldown = blade.fire_interval
	actor.swing_left = 0.3
	var origin: Vector3 = actor.cameras.shoulder.global_position
	var direction: Vector3 = actor.cameras.direction()
	var selected: Node3D; var closest := blade.range_metres
	for enemy in get_tree().get_nodes_in_group("sh_enemy"):
		if enemy.current <= 0: continue
		var target: Vector3 = enemy.global_position + Vector3.UP
		var offset := target - origin
		if offset.length() > closest or offset.normalized().dot(direction) < blade.hit_cone: continue
		var hit := _ray(origin, target)
		if hit.is_empty() or hit.collider == enemy: selected = enemy; closest = offset.length()
	if selected != null: selected.receive_hit(blade.damage + int(actor.state().level) - 1, actor)
	return true
func reload() -> bool: return false
