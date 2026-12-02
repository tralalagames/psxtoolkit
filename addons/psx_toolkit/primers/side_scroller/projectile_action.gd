class_name PSXSideProjectileAction
extends PSXAdventureProjectileAction
func use(actor: Node) -> bool:
	if not actor.preset.shooting: return false
	if cost_item_id != &"" and not actor.inventory.consume(cost_item_id, cost_quantity): return false
	var shot := preload("res://addons/psx_toolkit/primers/side_scroller/projectile.gd").new()
	shot.position = actor.global_position + Vector2(0, -12)
	shot.direction = actor.aim
	shot.source = actor
	shot.speed = speed
	shot.damage = damage
	shot.tint = tint
	actor.get_tree().current_scene.add_child(shot)
	return true

