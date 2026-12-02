class_name PSXAdventureCarryable
extends CharacterBody2D
@export var throw_damage := 2
@export var prompt := "Lift / throw"
@export var visual: Node2D
var carrier: Node2D
var thrower: Node2D
var flying := false
var travel := 0.0
var distance := 64.0
var speed := 135.0
var origin := Vector2.ZERO
var struck := {}
func _ready() -> void:
	add_to_group("adv_interactable")
	add_to_group("adv_weight")
	add_to_group("psx_save_state")
	origin = global_position
func can_interact(actor: Node) -> bool:
	return not is_instance_valid(carrier) and not flying and not is_instance_valid(actor.interaction.carried)
func interact(actor: Node) -> void:
	carrier = actor
	actor.interaction.carried = self
	collision_layer = 0
	collision_mask = 0
	z_index = 8
func throw_from(actor: Node2D, launch_speed: float, launch_distance: float) -> void:
	carrier = null
	thrower = actor
	global_position = actor.global_position + actor.facing * 9
	velocity = actor.facing * launch_speed
	speed = launch_speed
	distance = launch_distance
	travel = 0
	flying = true
	struck.clear()
	collision_mask = 1
	z_index = 5
func _physics_process(delta: float) -> void:
	var director := get_node_or_null("/root/PSX")
	if director != null and director.player_locked: return
	if not flying: return
	var collision := move_and_collide(velocity * delta)
	travel += speed * delta
	if visual != null: visual.position.y = -sin(clampf(travel / distance, 0, 1) * PI) * 22
	for body in get_tree().get_nodes_in_group("adv_damageable"):
		if body == thrower or struck.has(body) or not body.has_method("receive_hit"): continue
		if global_position.distance_to(body.global_position) < 15:
			if body.receive_hit(throw_damage, thrower, "throw"): struck[body] = true
	if collision != null or travel >= distance: drop_at(global_position)
func drop_at(point: Vector2) -> void:
	carrier = null
	flying = false
	global_position = point
	collision_layer = 8
	collision_mask = 1
	velocity = Vector2.ZERO
	z_index = 0
	if visual != null: visual.position.y = 0
func puzzle_weight() -> bool:
	return not flying and not is_instance_valid(carrier)

func capture_save_state() -> Dictionary:
	var point := carrier.global_position if is_instance_valid(carrier) else global_position
	return {"position": [point.x, point.y]}

func restore_save_state(state: Dictionary) -> void:
	if state.has("position"):
		drop_at(Vector2(state.position[0], state.position[1]))
