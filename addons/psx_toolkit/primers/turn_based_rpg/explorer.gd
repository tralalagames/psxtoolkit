class_name PSXRPGExplorer
extends Node
var actor: Node
var nearest: Node
func setup(owner_actor: Node) -> void:
	actor = owner_actor
	actor.add_to_group("psx_player")
	actor.checkpoint = actor.global_position
	actor.input_source.profile = actor.profile.controls
	actor.input_source.setup(actor)
	actor.health.setup(actor)
	actor.party.profile = actor.profile
	actor.party.setup(actor)
	actor.inventory.layout = actor.profile.inventory_layout
	actor.inventory.starting_items = actor.profile.items
	actor.inventory.starting_quantities = actor.profile.quantities
	actor.inventory.starter_grant_key = StringName("rpg:starter:" + actor.profile.save_profile.game_id)
	actor.inventory.setup(actor)
	actor.equipment.setup(actor)
func tick(delta: float) -> void:
	actor.equipment.tick(delta, {})
	if Input.is_action_just_pressed("pf_item"): actor.equipment.use()
func find_interaction() -> Node:
	nearest = null
	var best := 26.0 if actor is Node2D else 2.1
	for marker in get_tree().get_nodes_in_group("rpg_interactable"):
		if not marker.available(): continue
		var distance: float = marker.get("global_position").distance_to(actor.global_position)
		if distance < best: best = distance; nearest = marker
	return nearest
func _unhandled_input(event: InputEvent) -> void:
	if actor == null or get_node("/root/PSX").player_locked or event.is_echo(): return
	if event.is_action_pressed("pf_interact") or event.is_action_pressed("pf_jump"):
		var target := find_interaction()
		if target != null:
			target.activate(actor)
			get_viewport().set_input_as_handled()
func can_move() -> bool:
	if get_node("/root/PSX").player_locked: return false
	if actor.release_required:
		if Input.is_action_pressed("pf_jump") or Input.is_action_pressed("pf_interact"): return false
		actor.release_required = false
	return true
func capture() -> Dictionary:
	actor.party.sync_health()
	var position: Array
	var facing: Array
	if actor is Node3D:
		position = [actor.global_position.x, actor.global_position.y, actor.global_position.z]
		facing = [actor.facing.x, actor.facing.y, actor.facing.z]
	else:
		position = [actor.global_position.x, actor.global_position.y]
		facing = [actor.facing.x, actor.facing.y]
	return {"dimensions": 3 if actor is Node3D else 2, "position": position, "facing": facing, "health": {"current": actor.health.current, "maximum": actor.health.maximum}}
func restore(data: Dictionary) -> void:
	if actor is Node3D:
		actor.global_position = Vector3(data.position[0], data.position[1], data.position[2])
		actor.facing = Vector3(data.facing[0], data.facing[1], data.facing[2])
	else:
		actor.global_position = Vector2(data.position[0], data.position[1])
		actor.facing = Vector2(data.facing[0], data.facing[1])
	actor.checkpoint = actor.global_position
	actor.party.sync_health()
	actor.after_spawn()
