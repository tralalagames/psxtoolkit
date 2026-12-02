class_name PSXRailPlayer
extends CharacterBody3D
signal message(text: String)
@export var preset: PSXRailPreset
@export var rail: PSXGameplayRail3D
@export var map_mode := false
@export var input_source: PSXSideInput
@export var movement: PSXRailMotor
@export var combat: PSXRailCombat
@export var health: PSXAdventureHealth
@export var inventory: PSXAdventureInventory
@export var equipment: PSXAdventureEquipment
@export var visual: Node3D
var facing := Vector3.RIGHT
var checkpoint := Vector3.ZERO
var previous_feet := Vector3.ZERO
var previous_fall := 0.0
var dead := false
var release_required := false
var was_locked := false
var modules: Array[PSXAdventureModule] = []
func _ready() -> void:
	add_to_group("psx_player")
	checkpoint = global_position
	previous_feet = global_position
	health.maximum = preset.maximum_health
	for module in [input_source, movement, combat, health, inventory, equipment]:
		modules.append(module)
		module.setup(self)
	health.depleted.connect(_die)
	after_spawn()
func _physics_process(delta: float) -> void: step(delta, input_source.sample())
func step(delta: float, frame: Dictionary) -> void:
	var psx := get_node("/root/PSX")
	if dead or psx.player_locked:
		if not was_locked: prepare_save_menu()
		was_locked = true
		return
	was_locked = false
	if release_required:
		if frame.get("jump", false) or frame.get("shoot", false) or frame.get("ability", false) or frame.get("item", false): return
		release_required = false
	previous_feet = global_position
	previous_fall = velocity.y
	if health.enabled: health.tick(delta, frame)
	if movement.enabled: movement.tick(delta, frame)
	if combat.enabled and not map_mode: combat.tick(delta, frame)
	if equipment.enabled:
		equipment.tick(delta, {})
		if frame.get("item", false): equipment.use()
		if not map_mode and frame.get("ability", false): equipment.use_ability()
	if frame.get("previous", false): inventory.cycle_ability(-1)
	if frame.get("next", false): inventory.cycle_ability(1)
	if visual != null:
		visual.rotation.y = atan2(facing.x, facing.z)
		visual.visible = health.invulnerability <= 0 or fmod(health.invulnerability, 0.16) < 0.1
	if global_position.y < preset.fall_limit: _die()
func receive_hit(amount: int, source: Node = null, _kind := "contact") -> bool:
	if dead or get_node("/root/PSX").player_locked: return false
	var armor: PSXItem = inventory.equipped(&"armor")
	if armor != null and armor.behavior is PSXAdventureArmor: amount = maxi(1, amount - armor.behavior.defense)
	return health.receive(amount, source)
func bounce() -> void: velocity.y = preset.jump_speed * 0.85
func _die() -> void:
	if dead: return
	dead = true
	_respawn.call_deferred()
func _respawn() -> void:
	var psx := get_node("/root/PSX")
	psx.player_locked = true
	var transition := PSXTransition.new()
	transition.duration = 0.4
	await psx.transition_view(transition, func():
		global_position = checkpoint
		movement.cancel_action()
		health.current = health.maximum
		health.invulnerability = 1.2
		after_spawn()
	)
	dead = false
	psx.player_locked = false
	release_required = true
func after_spawn() -> void:
	if rail != null: movement.progress = rail.nearest(global_position)
	var camera := get_parent().get_node_or_null("CameraRig")
	if camera is PSXRailCamera: camera.snap()
func prepare_save_menu() -> void:
	for module in modules: module.cancel_action()
	release_required = true
func save_block_reason() -> String:
	if dead or health.current <= 0: return "Cannot save while defeated."
	if not is_on_floor(): return "Land before saving."
	return ""
func capture_player_save() -> Dictionary:
	return {"dimensions": 3, "position": _array(global_position), "facing": _array(facing),
		"health": {"current": health.current, "maximum": health.maximum}}
func validate_player_save(data: Dictionary) -> String:
	if int(data.get("dimensions", 2)) != 3: return "A 3D player needs a 3D save position."
	if not map_mode:
		if rail == null or rail.length() < 0.1: return "The saved stage is missing its movement rail."
		var position := Vector3(data.position[0], data.position[1], data.position[2])
		# Probe nodes are outside the tree. Validate in the authored room's local space.
		var authored_transform := rail.transform
		var ancestor := rail.get_parent()
		while ancestor is Node3D:
			authored_transform = ancestor.transform * authored_transform
			ancestor = ancestor.get_parent()
		var local := authored_transform.affine_inverse() * position
		local.y = 0
		var closest := rail.curve.sample_baked(rail.curve.get_closest_offset(local), true)
		if Vector2(local.x - closest.x, local.z - closest.z).length() > 1: return "Saved position no longer matches the edited movement rail."
	return ""
func restore_player_save(data: Dictionary) -> void:
	global_position = Vector3(data.position[0], data.position[1], data.position[2])
	facing = Vector3(data.facing[0], data.facing[1], data.facing[2])
	health.maximum = int(data.health.maximum)
	health.current = int(data.health.current)
	checkpoint = global_position
	velocity = Vector3.ZERO
	after_spawn()
	health.changed.emit(health.current, health.maximum)
static func _array(value: Vector3) -> Array: return [value.x, value.y, value.z]
