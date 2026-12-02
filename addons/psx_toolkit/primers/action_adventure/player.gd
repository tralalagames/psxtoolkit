class_name PSXAdventurePlayer
extends CharacterBody2D
signal message(text: String)
signal action_taken(action: StringName)
@export var input_source: PSXAdventureInput
@export var movement: PSXAdventureMovement
@export var combat: PSXAdventureCombat
@export var interaction: PSXAdventureInteraction
@export var equipment: PSXAdventureEquipment
@export var inventory: PSXAdventureInventory
@export var health: PSXAdventureHealth
@export var visual: Node2D
@export var tackle_on_any_action := true
var facing := Vector2.DOWN
var checkpoint := Vector2.ZERO
var was_locked := false
var dead := false
var release_required := false
var modules: Array[PSXAdventureModule] = []

func _ready() -> void:
	if not PSXAdventureInput.install_profile(input_source.profile if input_source != null else null):
		set_physics_process(false)
		return
	add_to_group("psx_player")
	add_to_group("adv_damageable")
	add_to_group("adv_weight")
	checkpoint = global_position
	for component in [input_source, movement, combat, interaction, equipment, inventory, health]:
		if component == null:
			push_error("Adventure player is missing a component. Assign its exported node reference.")
			set_physics_process(false)
			return
		modules.append(component)
		component.setup(self)
	health.depleted.connect(_die)

func _physics_process(delta: float) -> void:
	var frame := input_source.sample(delta) if input_source.enabled else {}
	step(delta, frame)

func step(delta: float, frame: Dictionary) -> void:
	var director := get_node_or_null("/root/PSX")
	var locked: bool = dead or (director != null and director.player_locked)
	if locked:
		if not was_locked:
			for component in modules: component.cancel_action()
		input_source.cancel_action()
		was_locked = true
		release_required = true
		return
	was_locked = false
	if release_required:
		if frame.get("primary_down", false) or frame.get("jump_pressed", false) or frame.get("item_pressed", false): return
		release_required = false
		frame = frame.duplicate()
		frame["primary_pressed"] = false
		frame["primary_released"] = false
	if health.enabled: health.tick(delta, frame)
	if interaction.enabled: interaction.tick(delta, frame)
	var primary: bool = frame.get("primary_pressed", false)
	var jump: bool = frame.get("jump_pressed", false)
	var item: bool = frame.get("item_pressed", false)
	var consumed := false
	# Throw owns primary while carrying. Run+tackle owns the three action buttons.
	if primary and interaction.enabled and is_instance_valid(interaction.carried):
		interaction.throw_carried()
		action_taken.emit(&"throw")
		consumed = true
	elif tackle_on_any_action and (primary or jump or item) and movement.tackle():
		action_taken.emit(&"tackle")
		consumed = true
	if not consumed:
		if primary:
			if interaction.enabled and interaction.activate():
				combat.cancel_action()
				action_taken.emit(&"interact")
			else:
				combat.press()
				action_taken.emit(&"attack")
		if jump and movement.jump(): action_taken.emit(&"jump")
		if item and movement.height == 0 and not combat.busy(): equipment.use()
	if director != null and director.player_locked: return
	if frame.get("previous_pressed", false): inventory.cycle_ability(-1)
	if frame.get("next_pressed", false): inventory.cycle_ability(1)
	if frame.get("ability_pressed", false) and movement.tackle_left <= 0: equipment.use_ability()
	if frame.get("primary_released", false): combat.release()
	if combat.enabled: combat.tick(delta, frame)
	if equipment.enabled: equipment.tick(delta, frame)
	if movement.enabled: movement.tick(delta, frame)
	else: velocity = Vector2.ZERO
	if visual != null:
		visual.position.y = -movement.height
		visual.modulate = Color(1, 0.55, 0.5) if health.invulnerability > 0 and fmod(health.invulnerability, 0.16) > 0.08 else Color.WHITE
		visual.queue_redraw()

func can_reach(point: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, point, 1)
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func receive_hit(amount: int, source: Node, _kind := "contact") -> bool:
	var director := get_node_or_null("/root/PSX")
	if dead or movement.height > 8 or (director != null and director.player_locked): return false
	var armor: PSXItem = inventory.equipped(&"armor")
	if armor != null and armor.behavior is PSXAdventureArmor:
		amount = maxi(1, amount - armor.behavior.defense)
	if health.receive(amount, source):
		combat.cancel_action()
		movement.cancel_action()
		return true
	return false

func _die() -> void:
	dead = true
	interaction.drop_carried()
	message.emit("Fallen. Returning to the room entrance...")
	_respawn.call_deferred()

func _respawn() -> void:
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree(): return
	var reset := func():
		global_position = checkpoint
		health.current = health.maximum
		health.invulnerability = 1.5
		movement.height = 0
		movement.vertical_speed = 0
		if visual != null: visual.position.y = 0
		health.changed.emit(health.current, health.maximum)
	var director := get_node_or_null("/root/PSX")
	if director != null:
		var profile := PSXTransition.new()
		profile.duration = 0.4
		await director.transition_view(profile, reset)
	else: reset.call()
	dead = false

func puzzle_weight() -> bool:
	return not dead and movement.height < 4

func save_block_reason() -> String:
	if dead or health.current <= 0 or movement.height > 0: return "Stand safely before saving."
	if is_instance_valid(interaction.carried): return "Put down the carried object first."
	return ""
func prepare_save_menu() -> void:
	for module in modules: module.cancel_action()
	release_required = true
func capture_player_save() -> Dictionary:
	return {"position": [global_position.x, global_position.y], "facing": [facing.x, facing.y], "health": {"current": health.current, "maximum": health.maximum}}
func restore_player_save(data: Dictionary) -> void:
	global_position = Vector2(data.position[0], data.position[1])
	checkpoint = global_position
	facing = Vector2(data.facing[0], data.facing[1])
	health.maximum = int(data.health.maximum)
	health.current = int(data.health.current)
	health.changed.emit(health.current, health.maximum)
