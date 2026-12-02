class_name PSXHorrorEnemy
extends CharacterBody3D
@export var maximum_health := 60
@export var speed := 1.0
@export var damage := 18
@export var detection_radius := 9.0
@export var attack_interval := 1.2
@export var defeated_flag: StringName
var current := 0
var cooldown := 0.0
var home := Vector3.ZERO
func _ready() -> void:
	add_to_group("psx_save_state"); add_to_group("sh_enemy")
	current = maximum_health; home = position
	if get_node("/root/PSX").get_flag(defeated_flag): current = 0; _refresh()
func _physics_process(delta: float) -> void:
	if current <= 0 or get_node("/root/PSX").player_locked: return
	var actor := get_tree().get_first_node_in_group("psx_player") as Node3D
	if actor == null or actor.dead: return
	cooldown = maxf(0, cooldown - delta)
	var offset := actor.global_position - global_position; offset.y = 0
	var distance := offset.length()
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, actor.global_position + Vector3.UP, 1)
	var visible_target := get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	velocity.x = 0; velocity.z = 0
	if distance < detection_radius and distance > 1 and visible_target:
		velocity.x = offset.normalized().x * speed; velocity.z = offset.normalized().z * speed
		rotation.y = atan2(offset.x, offset.z)
	elif distance <= 1.2 and cooldown <= 0 and visible_target:
		actor.receive_hit(damage, self); cooldown = attack_interval
	velocity.y = maxf(-20, velocity.y - 24 * delta); move_and_slide()
func receive_hit(amount: int, _source: Node = null) -> bool:
	if current <= 0 or amount <= 0: return false
	current = maxi(0, current - amount)
	if current == 0:
		if defeated_flag != &"": get_node("/root/PSX").set_flag(defeated_flag, true)
		_refresh()
	return true
func _refresh() -> void:
	visible = current > 0
	collision_layer = 4 if current > 0 else 0
	set_physics_process(current > 0)
func capture_save_state() -> Dictionary: return {"health": current, "position": [position.x, position.y, position.z]}
func restore_save_state(data: Dictionary) -> void:
	current = clampi(int(data.get("health", maximum_health)), 0, maximum_health)
	if data.has("position"): position = Vector3(data.position[0], data.position[1], data.position[2])
	_refresh()
