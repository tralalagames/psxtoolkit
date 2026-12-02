class_name PSXAdventureProjectileAction
extends PSXAdventureItemAction
@export var damage := 2
@export var speed := 170.0
@export var cost_item_id: StringName = &""
@export var cost_quantity := 1
@export var cooldown_seconds := 0.6
@export var tint := Color("a4d9ff")
func use(actor: Node) -> bool:
	if cost_item_id != &"" and not actor.inventory.consume(cost_item_id, cost_quantity):
		actor.message.emit("Need " + str(cost_quantity) + " " + str(cost_item_id) + ".")
		return false
	var shot := preload("res://addons/psx_toolkit/primers/action_adventure/projectile.gd").new()
	shot.position = actor.global_position + actor.facing * 11
	shot.direction = actor.facing
	shot.source = actor
	shot.speed = speed
	shot.damage = damage
	shot.targets_player = false
	shot.tint = tint
	actor.get_tree().current_scene.add_child(shot)
	return true

