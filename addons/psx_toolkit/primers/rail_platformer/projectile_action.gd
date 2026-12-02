class_name PSXRailProjectileAction
extends PSXAdventureProjectileAction
func use(actor: Node) -> bool:
	if not actor is PSXRailPlayer or not actor.preset.shooting: return false
	if cost_item_id != &"" and not actor.inventory.consume(cost_item_id, cost_quantity): return false
	var shot := preload("res://addons/psx_toolkit/primers/rail_platformer/projectile.gd").new()
	shot.position = actor.global_position + Vector3.UP * 0.65
	shot.direction = actor.facing
	shot.speed = speed
	shot.damage = damage
	shot.source = actor
	actor.get_tree().current_scene.add_child(shot)
	return true
