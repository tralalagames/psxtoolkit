extends PSXAction3DPlayer

var crouched := false
var hull: CollisionShape3D
var standing_size: Vector3
var stride := 0.0

func _ready() -> void:
	hull = find_children("*", "CollisionShape3D", false, false)[0]
	hull.shape = hull.shape.duplicate()
	standing_size = hull.shape.size
	super._ready()

func movement_speed() -> float:
	if crouched: return profile.walk_speed * profile.crouch_speed_multiplier
	return super.movement_speed()

func _physics_process(delta: float) -> void:
	if not dead and not paused and not release_required and not get_node("/root/PSX").player_locked:
		if Input.is_action_just_pressed("ns_crouch"): set_crouched(not crouched)
	super._physics_process(delta)
	var pace := Vector2(velocity.x,velocity.z).length()
	stride += pace * delta * 3.6
	var swing := sin(stride) * minf(pace, 4.0) * 0.045 if is_on_floor() else 0.0
	if visual.has_node("LeftBoot") and visual.has_node("RightBoot"):
		visual.get_node("LeftBoot").position.z = 0.02 + swing
		visual.get_node("RightBoot").position.z = 0.02 - swing

func set_crouched(value: bool) -> void:
	if crouched == value: return
	if not value:
		var query := PhysicsShapeQueryParameters3D.new()
		var overhead := BoxShape3D.new()
		overhead.size = Vector3(standing_size.x, standing_size.y * 0.42, standing_size.z)
		query.shape = overhead
		query.transform.origin = global_position + Vector3.UP * standing_size.y * 0.79
		query.collision_mask = collision_mask
		query.exclude = [get_rid()]
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty(): return
	crouched = value
	var height := 0.58 if crouched else 1.0
	hull.shape.size = standing_size * Vector3(1, height, 1)
	hull.position.y = hull.shape.size.y * 0.5
	visual.scale.y = height

func capture_player_save() -> Dictionary:
	var data := super.capture_player_save()
	data.crouched = crouched
	return data

func restore_player_save(data: Dictionary) -> void:
	super.restore_player_save(data)
	set_crouched(data.get("crouched", false))
	cameras.snap()
