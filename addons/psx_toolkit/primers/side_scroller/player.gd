class_name PSXSidePlayer
extends CharacterBody2D
signal message(text: String)
@export var preset: PSXSidePreset
@export var input_source: PSXSideInput
@export var movement: PSXSideMotor
@export var combat: PSXSideCombat
@export var inventory: PSXAdventureInventory
@export var equipment: PSXAdventureEquipment
@export var health: PSXAdventureHealth
@export var map_mode := false
var modules: Array[PSXAdventureModule] = []
var facing := Vector2.RIGHT
var aim := Vector2.RIGHT
var checkpoint := Vector2.ZERO
var previous_feet := Vector2.ZERO
var previous_fall := 0.0
var dead := false
var release_required := false
var was_locked := false
func _ready() -> void:
	add_to_group("psx_player")
	add_to_group("psx_save_state")
	checkpoint = global_position
	previous_feet = global_position
	if preset == null: preset = PSXSidePreset.new()
	health.maximum = preset.maximum_health
	for module in [input_source, movement, combat, inventory, equipment, health]:
		modules.append(module)
		module.setup(self)
	health.depleted.connect(_die)
	queue_redraw()
func _physics_process(delta: float) -> void:
	if map_mode: queue_redraw(); return
	step(delta, input_source.sample())
func step(delta: float, frame: Dictionary) -> void:
	var psx := get_node("/root/PSX")
	if dead or psx.player_locked:
		if not was_locked: prepare_save_menu()
		was_locked = true
		return
	was_locked = false
	if release_required:
		if frame.get("jump", false) or frame.get("shoot", false) or frame.get("item", false) or frame.get("ability", false): return
		release_required = false
	previous_feet = global_position
	previous_fall = velocity.y
	health.tick(delta, {})
	if movement.enabled: movement.tick(delta, frame)
	var vertical := float(frame.get("vertical", 0))
	var horizontal := float(frame.get("move", 0))
	aim = Vector2(horizontal, vertical).normalized() if absf(vertical) > 0.3 else facing
	if aim == Vector2.ZERO: aim = facing
	if combat.enabled: combat.tick(delta, frame)
	if frame.get("dash", false): movement.dash()
	if equipment.enabled:
		equipment.tick(delta, {})
		if frame.get("item", false): equipment.use()
		if frame.get("ability", false): equipment.use_ability()
	if frame.get("previous", false): inventory.cycle_ability(-1)
	if frame.get("next", false): inventory.cycle_ability(1)
	if global_position.y > 360: _die()
	queue_redraw()
func receive_hit(amount: int, source: Node = null, _kind := "contact") -> bool:
	if dead or get_node("/root/PSX").player_locked: return false
	var armor: PSXItem = inventory.equipped(&"armor")
	if armor != null and armor.behavior is PSXAdventureArmor: amount = maxi(1, amount - armor.behavior.defense)
	if health.receive(amount, source):
		velocity = Vector2(-facing.x * 90, -140)
		return true
	return false
func bounce() -> void:
	velocity.y = -200
	movement.extra_used = false
func _die() -> void:
	if dead: return
	dead = true
	_respawn.call_deferred()
func _respawn() -> void:
	var psx := get_node("/root/PSX")
	psx.player_locked = true
	var transition := PSXTransition.new()
	transition.duration = 0.35
	await psx.transition_view(transition, func():
		global_position = checkpoint
		velocity = Vector2.ZERO
		health.current = health.maximum
		health.invulnerability = 1.2
		movement.cancel_action()
	)
	dead = false
	psx.player_locked = false
	release_required = true
func save_block_reason() -> String:
	if dead or health.current <= 0: return "Cannot save while defeated."
	if not map_mode and not is_on_floor(): return "Land before saving."
	return ""
func prepare_save_menu() -> void:
	for module in modules: module.cancel_action()
	release_required = true
func capture_player_save() -> Dictionary:
	return {"position": [global_position.x, global_position.y], "facing": [facing.x, facing.y], "health": {"current": health.current, "maximum": health.maximum}}
func restore_player_save(data: Dictionary) -> void:
	global_position = Vector2(data.position[0], data.position[1])
	checkpoint = global_position
	velocity = Vector2.ZERO
	facing = Vector2(data.facing[0], data.facing[1])
	health.maximum = int(data.health.maximum)
	health.current = int(data.health.current)
	health.changed.emit(health.current, health.maximum)
func capture_save_state() -> Dictionary:
	return {"checkpoint": [checkpoint.x, checkpoint.y]}
func restore_save_state(state: Dictionary) -> void:
	var point = state.get("checkpoint")
	if point is Array and point.size() == 2 and (point[0] is float or point[0] is int) and (point[1] is float or point[1] is int): checkpoint = Vector2(point[0], point[1])
func _draw() -> void:
	var color := Color("7be2b7") if preset == null or preset.title == "Platformer" else (Color("f0b478") if preset.title == "Run and Gun" else Color("b8a2ee"))
	if health != null and health.invulnerability > 0 and fmod(health.invulnerability, 0.15) > 0.07: color = Color.WHITE
	draw_rect(Rect2(-7, -21, 14, 13), color.darkened(0.2))
	draw_rect(Rect2(-5, -27, 10, 9), Color("efd9b2"))
	draw_rect(Rect2(-6, -29, 12, 4), color)
	draw_rect(Rect2(1 if facing.x > 0 else -4, -24, 3, 3), Color("172b36"))
	draw_rect(Rect2(-6, -8, 5, 8), Color("263b54"))
	draw_rect(Rect2(1, -8, 5, 8), Color("263b54"))
	if not map_mode and combat != null and combat.slash_left > 0:
		draw_arc(Vector2(facing.x * 6, -13), 27, -1.3 if facing.x > 0 else 1.8, 1.3 if facing.x > 0 else 4.5, 10, Color("fff0ad"), 3)
	elif not map_mode and preset != null and preset.shooting:
		draw_line(Vector2(0, -13), aim * 16 + Vector2(0, -13), Color("d4dce1"), 4)
