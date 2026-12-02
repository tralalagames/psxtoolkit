extends SceneTree
const BUILDER = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
var failures := 0
var checks := 0
var director: Node
var hero: PSXAdventurePlayer
var enemy: PSXAdventureEnemy
var actions: Array[StringName] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	director = root.get_node("PSX")
	director.item_presentation_started.connect(func(_item): director.item_presentation.accept())
	director.dialogue_changed.connect(func(text):
		if not text.is_empty(): director.set_deferred("_dialogue_accepted", true)
	)
	change_scene_to_file("res://examples/adventure/courtyard.tscn")
	await scene_changed
	await physics_frame
	_bind()
	enemy = current_scene.get_node("Sentinel")
	enemy.set_physics_process(false)
	_check(hero.modules.size() == 7, "Player binds seven independent components")
	_check(hero.inventory.count(&"herb") == 3 and hero.inventory.count(&"coins") == 25, "Consumables and currency have independent quantities")
	_check(hero.inventory.equipped(&"weapon").id == &"sword" and hero.inventory.equipped(&"armor").id == &"tunic", "Weapon and armor occupy distinct slots")
	_check(hero.inventory.equipped(&"item").id == &"herb" and hero.inventory.equipped(&"ability").id == &"bow", "Quick item and ability equip independently")
	_check(not hero.inventory.equip(&"armor", &"herb") and not hero.inventory.equip(&"ability", &"coins"), "Incompatible categories cannot enter equipment slots")
	_check(not hero.inventory.equip(&"weapon", &"unowned"), "Unowned equipment cannot be equipped")
	_check(hero.inventory.equip(&"weapon", &"greatsword"), "Alternative weapon can be equipped")
	await _frames(1)
	_check(hero.combat.damage == 2 and is_equal_approx(hero.combat.charge_seconds, 1), "Equipped weapon changes combat stats")
	hero.inventory.equip(&"weapon", &"sword")
	await _frames(1)
	var controls := hero.input_source.profile
	_check(controls.validate().is_empty(), "Generated control profile validates")
	_check(_has_key(&"adv_jump", KEY_K) and _has_key(&"adv_jump", KEY_SPACE), "Jump accepts both K and Space")
	_check(_has_button(&"adv_primary", JOY_BUTTON_X) and _has_button(&"adv_jump", JOY_BUTTON_A), "West/Square attacks and South/Cross jumps")
	_check(_has_button(&"adv_item", JOY_BUTTON_B) and _has_button(&"adv_ability", JOY_BUTTON_Y), "East/Circle uses item and North/Triangle uses ability")
	_check(_has_button(&"adv_previous", JOY_BUTTON_LEFT_SHOULDER) and _has_key(&"adv_next", KEY_O), "Shoulder buttons and U/O cycle abilities")
	var swapped := controls.duplicate(true) as PSXAdventureControls
	swapped.binding(&"adv_item").button = JOY_BUTTON_Y
	swapped.binding(&"adv_ability").button = JOY_BUTTON_B
	_check(PSXAdventureInput.install_profile(swapped), "B/Y swap applies from a resource")
	_check(_has_button(&"adv_item", JOY_BUTTON_Y) and _has_button(&"adv_ability", JOY_BUTTON_B) and not _has_button(&"adv_item", JOY_BUTTON_B), "Swap removes old binding and assigns new actions")
	ResourceSaver.save(swapped, "res://.godot/swapped-controls.tres")
	var saved := ResourceLoader.load("res://.godot/swapped-controls.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as PSXAdventureControls
	_check(saved.binding(&"adv_item").button == JOY_BUTTON_Y, "Control swap survives serialization")
	PSXAdventureInput.install_profile(controls)
	var conflict := controls.duplicate(true) as PSXAdventureControls
	conflict.binding(&"adv_item").button = JOY_BUTTON_Y
	_check(not conflict.validate().is_empty(), "Profile reports accidental duplicate button assignments")
	conflict.bindings.pop_back()
	_check(not conflict.validate().is_empty(), "Profile reports missing required actions")
	# Feed actual hardware-shaped events through Godot InputMap.
	_key(KEY_D, true)
	await process_frame
	_check(hero.input_source.sample(0.01).move.x > 0.9, "Physical WASD event maps to movement")
	_key(KEY_D, false)
	await process_frame
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1
	Input.parse_input_event(stick)
	await process_frame
	_check(hero.input_source.sample(0.01).move.x > 0.9, "Left analog stick maps to movement")
	stick = InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 0
	Input.parse_input_event(stick)
	await process_frame
	hero.input_source.sample(0.01)
	var dpad := InputEventJoypadButton.new()
	dpad.button_index = JOY_BUTTON_DPAD_RIGHT
	dpad.pressed = true
	Input.parse_input_event(dpad)
	Input.flush_buffered_events()
	_check(hero.input_source.sample(0.01).move.x > 0.9, "D-pad maps to the same movement action")
	dpad = InputEventJoypadButton.new()
	dpad.button_index = JOY_BUTTON_DPAD_RIGHT
	dpad.pressed = false
	Input.parse_input_event(dpad)
	Input.flush_buffered_events()
	hero.input_source.sample(0.01)
	hero.input_source.cancel_action()
	Input.action_press("adv_right")
	hero.input_source.sample(0.01)
	Input.action_release("adv_right")
	hero.input_source.sample(0.08)
	Input.action_press("adv_right")
	_check(hero.input_source.sample(0.08).run == Vector2.RIGHT, "Two direction taps inside window request run")
	Input.action_release("adv_right")
	hero.input_source.sample(0.01)
	hero.position = Vector2(45, 180)
	await _frames(10, {"move": Vector2.RIGHT})
	_check(hero.position.x > 54, "Walk moves the body")
	var start := hero.position
	await _frames(10, {"move": Vector2(1, -1)})
	_check(hero.position.distance_to(start) < 12.1, "Diagonal speed is normalized")
	await _frames(1, {"move": Vector2.RIGHT, "run": Vector2.RIGHT})
	_check(hero.movement.running and hero.velocity.length() > 110, "Run uses its separate configurable speed")
	await _frames(1, {"move": Vector2.RIGHT, "jump_pressed": true})
	_check(hero.movement.tackle_left > 0 and hero.movement.height == 0, "Run plus jump triggers tackle instead of jump")
	await _frames(50)
	_check(hero.movement.tackle_left == 0 and not hero.movement.running, "Tackle finishes and releases movement")
	for button in ["primary_pressed", "item_pressed"]:
		hero.position = Vector2(45, 180)
		hero.movement.running = true
		hero.movement.cooldown = 0
		var consumables: int = hero.inventory.count(&"herb")
		await _frames(1, {"move": Vector2.RIGHT, button: true})
		_check(hero.movement.tackle_left > 0 and not hero.combat.holding and hero.inventory.count(&"herb") == consumables, "Run + %s tackles without charging or using an item" % button)
		await _frames(40)
	hero.position = Vector2(130, 150)
	await _frames(15, {"move": Vector2.RIGHT})
	_check(hero.position.x < 146, "Low obstacle blocks grounded movement")
	hero.position = Vector2(130, 150)
	await _frames(1, {"move": Vector2.RIGHT, "jump_pressed": true})
	await _frames(39, {"move": Vector2.RIGHT})
	_check(hero.position.x > 166 and hero.movement.height > 0, "Jump crosses low obstacle using independent height")
	await _frames(15)
	_check(hero.movement.height == 0 and hero.get_collision_mask_value(3), "Landing restores low-obstacle collision")
	# Shared primary priority: sign, carrying/throw, then sword.
	hero.position = Vector2(63, 110)
	hero.facing = Vector2.UP
	await _frames(1, {"primary_pressed": true, "primary_down": true})
	_check(actions.back() == &"interact" and not hero.combat.holding, "Facing a sign consumes primary without attacking")
	await _frames(1, {"primary_released": true})
	hero.position = Vector2(86, 154)
	hero.facing = Vector2.RIGHT
	await _frames(1, {"primary_pressed": true})
	_check(is_instance_valid(hero.interaction.carried), "Primary lifts a nearby pot")
	enemy.position = Vector2(135, 154)
	enemy.health.current = 20
	await _frames(1, {"primary_pressed": true})
	_check(not is_instance_valid(hero.interaction.carried) and current_scene.get_node("PracticePot").flying, "Primary throws carried pot without attacking")
	await _frames(35)
	_check(not current_scene.get_node("PracticePot").flying, "Thrown pot lands and can be reused")
	_check(enemy.health.current == 18, "A thrown pot damages an enemy once per throw")
	enemy.health.invulnerability = 0
	enemy.position = Vector2(230, 175)
	hero.position = Vector2(209, 175)
	hero.facing = Vector2.RIGHT
	enemy.health.maximum = 20
	enemy.health.current = 20
	await _frames(1, {"primary_pressed": true, "primary_down": true})
	_check(enemy.health.current == 19, "Sword damages a target once per swing")
	await _frames(44, {"primary_down": true})
	_check(enemy.health.current == 19, "Holding does not repeatedly apply normal attack damage")
	enemy.health.invulnerability = 0
	await _frames(1, {"primary_released": true})
	_check(enemy.health.current == 16, "Hold then release performs the charged attack")
	await _frames(25)
	var blocker := StaticBody2D.new()
	blocker.position = Vector2(220, 175)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(2, 30)
	shape.shape = rectangle
	blocker.add_child(shape)
	current_scene.add_child(blocker)
	await physics_frame
	enemy.health.invulnerability = 0
	var prior_health := enemy.health.current
	await _frames(1, {"primary_pressed": true})
	_check(enemy.health.current == prior_health, "Melee attacks cannot pass through solid walls")
	blocker.queue_free()
	await _frames(25, {"primary_released": true})
	# Equipped item never spends at full health; ability ammo and cooldown are separate.
	hero.position = Vector2(45, 180)
	hero.health.current = hero.health.maximum
	var herbs: int = hero.inventory.count(&"herb")
	_check(not hero.equipment.use() and hero.inventory.count(&"herb") == herbs, "Full-health use does not waste consumables")
	hero.health.current = 2
	_check(hero.equipment.use() and hero.health.current == 6 and hero.inventory.count(&"herb") == herbs - 1, "Quick item heals and consumes one stack unit")
	var arrows: int = hero.inventory.count(&"arrows")
	_check(hero.equipment.use_ability() and hero.inventory.count(&"arrows") == arrows - 1, "Bow ability consumes ammunition")
	_check(not hero.equipment.use_ability(), "Ability cooldown blocks repeated use")
	hero.inventory.cycle_ability(1)
	_check(hero.inventory.equipped(&"ability").id == &"spark" and hero.inventory.equipped(&"item").id == &"herb", "Ability cycling preserves the consumable slot")
	_check(hero.equipment.use_ability() and hero.inventory.count(&"arrows") == arrows - 1, "Magic action uses its own cost policy")
	hero.inventory.cycle_ability(-1)
	_check(not hero.equipment.use_ability(), "Cycling away and back cannot bypass an ability cooldown")
	_check(not hero.inventory.consume(&"coins", 100) and hero.inventory.count(&"coins") == 25, "Currency cannot go negative")
	hero.health.invulnerability = 0
	hero.health.current = 8
	hero.receive_hit(3, enemy)
	_check(hero.health.current == 6, "Equipped armor reduces incoming damage")
	var held := hero.position
	director.player_locked = true
	await _frames(3, {"move": Vector2.RIGHT, "primary_pressed": true})
	_check(hero.position == held and not hero.combat.holding, "Cutscene lock stops movement and pending charge")
	director.player_locked = false
	await _frames(1)
	# Configurable systems can be disabled/replaced without editing input routing.
	hero.movement.enabled = false
	await _frames(5, {"move": Vector2.RIGHT, "jump_pressed": true})
	_check(hero.position == held and hero.movement.height == 0, "Disabling movement also disables jumping")
	hero.movement.enabled = true
	var old_movement := hero.movement
	var replacement := PSXAdventureMovement.new()
	replacement.walk_speed = 25
	hero.add_child(replacement)
	replacement.setup(hero)
	hero.movement = replacement
	await _frames(1, {"move": Vector2.RIGHT})
	_check(is_equal_approx(hero.velocity.length(), 25), "Movement component can be replaced through its contract")
	hero.movement = old_movement
	replacement.queue_free()
	hero.health.invulnerability = 0
	hero.receive_hit(99, enemy)
	_check(hero.dead, "Lethal damage enters the respawn flow")
	await create_timer(1.2).timeout
	_check(not hero.dead and hero.health.current == hero.health.maximum and hero.position == hero.checkpoint, "Respawn restores health at checkpoint under a transition")
	await _frames(1)
	# Portal uses persistent director; new player keeps inventory/loadout/health.
	var current_health := hero.health.current
	_check(await director.enter_adventure_room("res://examples/adventure/moonwell.tscn"), "Room handoff succeeds")
	_bind()
	await _frames(1)
	_check(hero.inventory.count(&"herb") == herbs - 1 and hero.health.current == current_health, "Room change preserves health and inventory without regranting starters")
	_check(hero.inventory.equipped(&"ability").id == &"bow", "Loadout survives a room transition")
	var gate: PSXAdventureGate = current_scene.get_node("MoonGate")
	_check(not gate.is_open, "Puzzle gate starts closed")
	hero.position = Vector2(101, 95)
	hero.facing = Vector2.UP
	await _frames(1, {"primary_pressed": true})
	_check(director.get_flag(&"adventure_lever") and not gate.is_open, "Lever alone cannot solve multi-condition puzzle")
	hero.position = Vector2(83, 149)
	hero.facing = Vector2.RIGHT
	await _frames(1, {"primary_pressed": true})
	_check(is_instance_valid(hero.interaction.carried), "Puzzle pot uses the same carry component")
	hero.position = Vector2(124, 149)
	await _frames(1, {"primary_pressed": true})
	hero.position = Vector2(60, 150)
	await _frames(40)
	_check(director.get_flag(&"adventure_plate") and not gate.is_open, "Thrown pot weights plate; missing key still blocks gate")
	hero.position = Vector2(239, 98)
	hero.facing = Vector2.UP
	await _frames(1, {"primary_pressed": true})
	while director._item_busy: await process_frame
	await _frames(3)
	_check(hero.inventory.count(&"shrine_key") == 1 and gate.is_open, "Chest award satisfies key condition and opens gate")
	_check(director.get_flag(&"adventure_gate"), "Solved gate latches shared state")
	# Trigger the actual exit Area, rather than only calling the room API.
	hero.position = Vector2(400, 145)
	var timeout := 0
	while current_scene.scene_file_path != "res://examples/adventure/sanctuary.tscn" and timeout < 180:
		await physics_frame
		timeout += 1
	while director.transitions.busy: await process_frame
	_check(current_scene.scene_file_path.ends_with("sanctuary.tscn"), "Unlocked exit Area loads the boss room")
	if not current_scene.scene_file_path.ends_with("sanctuary.tscn"):
		quit(1)
		return
	_bind()
	var boss: PSXAdventureEnemy = current_scene.get_node("Warden")
	boss.set_physics_process(false)
	boss.brain.state = "windup"
	boss.brain.tick(0, {})
	_check(not boss.receive_hit(3, hero), "Boss armor blocks damage during windup")
	boss.brain.state = "recover"
	boss.brain.remaining = 1
	boss.brain.tick(0, {})
	_check(boss.receive_hit(3, hero), "Recovery exposes boss vulnerability")
	boss.health.current = 9
	boss.brain.tick(0, {})
	_check(boss.brain.phase_index == 1 and boss.brain.phases[1].projectile_count == 5, "Health threshold selects second boss phase")
	boss.brain.state = "dash"
	boss.brain.remaining = 0
	boss.brain.tick(0.016, {})
	var shots := 0
	for child in current_scene.get_children():
		if child.get_script() == load("res://addons/psx_toolkit/primers/action_adventure/projectile.gd"): shots += 1
	_check(shots >= 5, "Second phase produces its configured projectile burst")
	boss.health.invulnerability = 0
	boss.health.vulnerable = true
	boss.receive_hit(99, hero)
	await process_frame
	while director.running: await process_frame
	_check(director.get_flag(&"adventure_boss_defeated") and director.get_flag(&"adventure_complete"), "Boss defeat hands off to victory cutscene")
	# Generation creates independent, editable resources and refuses accidental overwrite.
	var fixture := "res://.godot/adventure-generated-check"
	var generated := BUILDER.generate(fixture, true)
	_check(generated.error == OK and ResourceLoader.exists(fixture + "/player.tscn"), "Primer generates a standalone editable player and three rooms")
	_check(BUILDER.generate(fixture).error == ERR_ALREADY_EXISTS, "Generator refuses to overwrite an existing primer")
	var generated_profile := load(fixture + "/controls.tres") as PSXAdventureControls
	_check(generated_profile != controls, "Generated project has an independent controls resource")
	print("Adventure checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)

func _bind() -> void:
	hero = current_scene.get_node("Player")
	hero.set_physics_process(false)
	hero.action_taken.connect(func(action): actions.append(action))

func _frames(count: int, frame: Dictionary = {}) -> void:
	for tick in count:
		await physics_frame
		hero.step(1.0 / 60.0, frame)

func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _has_key(action: StringName, key: Key) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == key: return true
	return false
func _has_button(action: StringName, button: JoyButton) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton and event.button_index == button: return true
	return false
func _check(value: bool, message: String) -> void:
	checks += 1
	if value: print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
