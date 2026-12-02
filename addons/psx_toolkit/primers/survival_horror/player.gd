class_name PSXHorrorPlayer
extends CharacterBody3D
signal message(text: String)
@export var profile: PSXHorrorProfile
@export var inventory: PSXHorrorInventory
@export var health: PSXAdventureHealth
@export var equipment: PSXAdventureEquipment
@export var input_source: PSXSideInput
@export var combat: PSXHorrorCombat
@export var visual: Node3D
var cameras: PSXHorrorCameras
var facing := Vector3.FORWARD
var checkpoint := Vector3.ZERO
var aiming := false
var dead := false
var combat_view := 0
var release_required := false
var movement_basis := Basis.IDENTITY
var moving := false
var last_input := Vector2.ZERO
var mouse_motion := Vector2.ZERO
var previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
func _ready() -> void:
	add_to_group("psx_player")
	checkpoint = global_position
	combat_view = profile.combat_view
	input_source.profile = profile.controls; input_source.setup(self)
	health.maximum = profile.maximum_health; health.setup(self)
	inventory.profile = profile; inventory.setup(self)
	equipment.setup(self); combat.setup(self)
	cameras = get_parent().get_node("Cameras"); cameras.setup(self)
	health.depleted.connect(_die)
func _physics_process(delta: float) -> void:
	if dead: velocity = Vector3.ZERO; return
	var psx := get_node("/root/PSX")
	if psx.player_locked:
		velocity = Vector3.ZERO
		# Keep the current camera throughout fades; return to exploration on unlock.
		release_required = true
		return
	if release_required:
		set_aiming(false)
		if Input.is_action_pressed("sh_aim") or Input.is_action_pressed("sh_fire") or Input.is_action_pressed("sh_interact"): return
		release_required = false
	health.tick(delta, {}); equipment.tick(delta, {}); combat.tick(delta, {})
	set_aiming(Input.is_action_pressed("sh_aim"))
	var input := Input.get_vector("sh_left", "sh_right", "sh_up", "sh_down")
	if aiming:
		velocity = Vector3.ZERO
		if combat_view == PSXHorrorProfile.CombatView.SHOULDER:
			var look := input + Input.get_vector("sh_look_left", "sh_look_right", "sh_look_up", "sh_look_down")
			cameras.look(look.limit_length() * profile.aim_speed * delta + mouse_motion * profile.mouse_sensitivity)
			facing = Vector3(sin(cameras.yaw), 0, cos(cameras.yaw))
			cameras.update_shoulder()
		elif input.length_squared() > 0.01: facing = _direction(input, cameras.fixed.global_basis)
		var gun := combat.weapon()
		if Input.is_action_just_pressed("sh_fire") or (gun != null and gun.automatic and Input.is_action_pressed("sh_fire")): combat.fire()
	else:
		cameras.select_fixed()
		# Preserve held movement across a fixed-camera cut until release/change of direction.
		if not moving or input.distance_to(last_input) > 0.5: movement_basis = cameras.fixed.global_basis
		moving = input.length_squared() > 0.01
		last_input = input
		var direction := _direction(input, movement_basis)
		var speed := profile.walk_speed * (profile.run_multiplier if Input.is_action_pressed("sh_run") else 1.0)
		velocity.x = direction.x * speed; velocity.z = direction.z * speed
		velocity.y = maxf(-20, velocity.y - 24 * delta)
		move_and_slide()
		if moving: facing = direction.normalized()
	visual.rotation.y = atan2(facing.x, facing.z)
	mouse_motion = Vector2.ZERO
	if Input.is_action_just_pressed("sh_item"): equipment.use()
func _direction(input: Vector2, basis: Basis) -> Vector3:
	var right := basis.x; right.y = 0
	var back := basis.z; back.y = 0
	return (right.normalized() * input.x + back.normalized() * input.y).limit_length()
func set_aiming(value: bool) -> void:
	if aiming == value: return
	aiming = value; moving = false; mouse_motion = Vector2.ZERO
	if aiming:
		velocity = Vector3.ZERO; cameras.begin_aim()
		if combat_view == PSXHorrorProfile.CombatView.SHOULDER:
			previous_mouse_mode = Input.mouse_mode; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = previous_mouse_mode
		cameras.select_fixed(true)
func switch_view() -> void:
	if not profile.allow_view_switch: return
	var was_aiming := aiming
	set_aiming(false)
	combat_view = 1 - combat_view
	set_aiming(was_aiming)
	message.emit("Shoulder aim" if combat_view == 1 else "Fixed-camera aim")
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and aiming and not get_node("/root/PSX").player_locked: mouse_motion += event.relative
func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or get_node("/root/PSX").player_locked or dead: return
	if event.is_action_pressed("sh_view"): switch_view(); get_viewport().set_input_as_handled()
	if event.is_action_pressed("sh_interact") and not aiming and not release_required:
		var target := nearest()
		if target != null: target.activate(self); get_viewport().set_input_as_handled()
func nearest() -> Node:
	var result: Node
	var distance := 1.8
	for marker in get_tree().get_nodes_in_group("sh_interactable"):
		if not marker.available(): continue
		var next: float = marker.global_position.distance_to(global_position)
		if next < distance: result = marker; distance = next
	return result
func receive_hit(amount: int, source: Node = null) -> bool:
	if dead or get_node("/root/PSX").player_locked: return false
	var armor: PSXItem = inventory.equipped(&"armor")
	if armor != null and armor.behavior is PSXAdventureArmor: amount = maxi(1, amount - armor.behavior.defense)
	return health.receive(amount, source)
func _die() -> void:
	dead = true
	get_parent().get_node("HUD").show_defeat()
func prepare_save_menu() -> void:
	set_aiming(false); velocity = Vector3.ZERO; release_required = true
func save_block_reason() -> String:
	if dead or health.current <= 0: return "Cannot save while defeated."
	if aiming: return "Lower your weapon first."
	return "Stand on solid ground to save." if not is_on_floor() else ""
func capture_player_save() -> Dictionary:
	return {"dimensions": 3, "position": _array(global_position), "facing": _array(facing), "health": {"current": health.current, "maximum": health.maximum}}
func restore_player_save(data: Dictionary) -> void:
	global_position = Vector3(data.position[0], data.position[1], data.position[2])
	facing = Vector3(data.facing[0], data.facing[1], data.facing[2])
	health.maximum = int(data.health.maximum); health.current = int(data.health.current)
	checkpoint = global_position; after_spawn()
func after_spawn() -> void:
	aiming = false; velocity = Vector3.ZERO; moving = false; release_required = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visual.rotation.y = atan2(facing.x, facing.z)
	if cameras != null: cameras.snap()
func validate_player_save(data: Dictionary) -> String:
	var occupied := 0
	for id in data.inventory:
		if data.inventory[id] > profile.limit(id): return "Saved stack exceeds inventory rules."
		if data.inventory[id] > 0: occupied += 1
	if occupied > profile.inventory_capacity: return "Saved inventory exceeds capacity."
	var state = data.get("game_state", {}).get("horror", {})
	if not state is Dictionary or not state.get("storage", {}) is Dictionary: return "Invalid item storage."
	for id in state.get("storage", {}):
		var amount = state.storage[id]
		if not data.catalog.has(id) or not (amount is float or amount is int) or not is_finite(amount) or amount != floor(amount) or amount < 0 or amount > 999999: return "Invalid stored item."
	return ""
func _exit_tree() -> void: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
static func _array(value: Vector3) -> Array: return [value.x, value.y, value.z]
