class_name PSXSideCombat
extends PSXAdventureModule
var cooldown := 0.0
var slash_left := 0.0
var struck := {}
func tick(delta: float, frame: Dictionary) -> void:
	cooldown = maxf(0, cooldown - delta)
	slash_left = maxf(0, slash_left - delta)
	var item: PSXItem = actor.inventory.equipped(&"weapon")
	if item == null or not item.behavior is PSXSideWeapon: return
	var weapon: PSXSideWeapon = item.behavior
	if cooldown <= 0:
		if weapon.mode == PSXSideWeapon.Mode.GUN and actor.preset.shooting and frame.get("shoot", false):
			cooldown = weapon.cooldown
			for index in weapon.projectile_count:
				var shot := preload("res://addons/psx_toolkit/primers/side_scroller/projectile.gd").new()
				shot.direction = actor.aim.rotated(deg_to_rad((index - (weapon.projectile_count - 1) * 0.5) * weapon.spread_degrees))
				shot.position = actor.global_position + Vector2(0, -12)
				shot.source = actor
				shot.damage = weapon.damage
				shot.speed = weapon.projectile_speed
				shot.tint = weapon.tint
				actor.get_tree().current_scene.add_child(shot)
		elif weapon.mode == PSXSideWeapon.Mode.SWORD and actor.preset.melee and frame.get("attack", false):
			cooldown = weapon.cooldown
			slash_left = 0.16
			struck.clear()
	if slash_left > 0:
		var center: Vector2 = actor.global_position + Vector2(actor.facing.x * weapon.reach * 0.5, -12)
		for enemy in actor.get_tree().get_nodes_in_group("side_enemy"):
			if struck.has(enemy) or enemy.dead: continue
			var offset: Vector2 = enemy.global_position + Vector2(0, -8) - center
			if absf(offset.x) <= weapon.reach * 0.5 + 7 and absf(offset.y) < 15:
				var ray := PhysicsRayQueryParameters2D.create(actor.global_position + Vector2(0, -12), enemy.global_position + Vector2(0, -8), 1)
				if actor.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
					enemy.receive_hit(weapon.damage, actor, "sword")
					struck[enemy] = true
func cancel_action() -> void:
	slash_left = 0
	struck.clear()
