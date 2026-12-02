class_name PSXAdventureInteraction
extends PSXAdventureModule
signal target_changed(target: Node)
@export var reach := 26.0
@export_range(-1, 1, 0.05) var facing_dot := 0.4
@export var throw_speed := 135.0
@export var throw_distance := 64.0
var target: Node2D
var carried: Node2D
func tick(_delta: float, _frame: Dictionary) -> void:
	var next: Node2D
	var best := INF
	if actor.movement.height < 1 and not is_instance_valid(carried):
		for candidate in actor.get_tree().get_nodes_in_group("adv_interactable"):
			if not candidate.has_method("can_interact") or not candidate.can_interact(actor): continue
			var offset: Vector2 = candidate.global_position - actor.global_position
			if offset.length() > reach or (offset.length() > 5 and offset.normalized().dot(actor.facing) < facing_dot): continue
			if not actor.can_reach(candidate.global_position): continue
			if offset.length() < best:
				best = offset.length()
				next = candidate
	if next != target:
		target = next
		target_changed.emit(target)
	if is_instance_valid(carried): carried.global_position = actor.global_position + Vector2(0, -23 - actor.movement.height)
func activate() -> bool:
	if not enabled or actor.movement.height > 0 or not is_instance_valid(target): return false
	if not target.can_interact(actor): return false
	actor.movement.running = false
	target.interact(actor)
	return true
func throw_carried() -> bool:
	if not is_instance_valid(carried): return false
	var object := carried
	carried = null
	object.throw_from(actor, throw_speed, throw_distance)
	return true
func drop_carried() -> void:
	if is_instance_valid(carried):
		carried.drop_at(actor.global_position)
	carried = null
