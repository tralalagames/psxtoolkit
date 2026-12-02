extends SceneTree
var checks := 0
var failures := 0
var psx: Node
var hero: PSXSidePlayer
var world: PSXStageWorld
var max_jump := 0.0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX")
	psx.saves.storage_root = "user://psx-side-tests/" + str(Time.get_ticks_usec())
	psx.item_presentation_started.connect(func(_item): psx.item_presentation.accept())
	for kind in ["platformer", "run_and_gun", "metroidvania"]:
		var definition := load("res://examples/" + kind + "/world.tres") as PSXStageWorld
		_check(definition.validate().is_empty(), kind + " world has valid unique nodes and scene routes")
	world = load("res://examples/platformer/world.tres")
	_check(await psx.stages.enter(world, world.start), "Platformer opens its world map")
	hero = current_scene.get_node("Player")
	_check(hero.map_mode and hero.inventory.count(&"trail_coins") == 1, "Map avatar uses shared inventory and starter state")
	_check(await current_scene.travel(Vector2.RIGHT), "Map travels along the initial unlocked route")
	_check(current_scene.selected == &"meadow", "World map movement selects the connected stage")
	_check(not await current_scene.travel(Vector2.RIGHT), "Uncleared stage blocks the next route")
	_check(not await psx.stages.enter(world, &"ridge"), "Direct entry cannot bypass node unlock requirements")
	_check(await psx.stages.enter(world, &"meadow"), "Selected stage loads behind a transition")
	_bind()
	await _frames(8)
	_check(hero.is_on_floor(), "Platformer uses a real floor collision")
	var begin := hero.position.x
	await _frames(20, {"move": 1.0})
	_check(hero.position.x > begin + 15 and hero.velocity.x <= hero.preset.walk_speed, "Walking accelerates toward configured speed")
	await _frames(15, {"move": 1.0, "run": true})
	_check(is_equal_approx(hero.velocity.x, hero.preset.run_speed), "Run reaches its separate speed")
	hero.position = Vector2(90, 198)
	hero.velocity = Vector2.ZERO
	await _frames(4)
	await _frames(1, {"jump": true})
	_check(hero.velocity.y < -200, "Grounded jump applies configured impulse")
	var ascent := absf(hero.velocity.y)
	await _frames(1, {"jump_up": true})
	_check(absf(hero.velocity.y) < ascent * 0.6, "Releasing jump produces a short hop")
	await _frames(50)
	hero.position = Vector2(480, 190)
	hero.velocity = Vector2.ZERO
	hero.movement.coyote = 0.08
	hero.movement.tick(0.016, {"jump": true})
	_check(hero.velocity.y < 0, "Coyote window permits a late jump")
	hero.position = Vector2(90, 190)
	hero.velocity = Vector2(0, 100)
	hero.movement.coyote = 0
	hero.movement.extra_used = true
	await _frames(1, {"jump": true})
	await _frames(6)
	_check(hero.velocity.y < 0, "Buffered jump fires on landing")
	hero.position = Vector2(90, 198)
	hero.velocity = Vector2.ZERO
	await _frames(20)
	var classic := hero.preset
	_check(classic.stomp and not classic.melee and not classic.shooting and not classic.show_inventory, "Classic preset enables stomp without unwanted combat or inventory UI")
	var enemy: PSXSideEnemy = current_scene.get_node("Walker")
	enemy.set_physics_process(false)
	enemy.position = Vector2(130, 198)
	hero.position = Vector2(130, 179)
	hero.previous_feet = Vector2(130, 178)
	hero.previous_fall = 140
	enemy._physics_process(0)
	_check(enemy.dead and hero.velocity.y < 0, "Descending onto a head defeats the enemy and bounces the player")
	var checkpoint: PSXSideMarker = current_scene.get_node("Checkpoint")
	hero.position = Vector2(620, 198)
	checkpoint._touch(hero)
	_check(hero.checkpoint == checkpoint.position and checkpoint.active, "Stage checkpoint replaces the respawn location")
	hero.position = Vector2(500, 390)
	hero._die()
	while hero.dead: await process_frame
	_check(hero.position == checkpoint.position and hero.health.current == hero.health.maximum, "Falling restores the checkpoint under transition cover")
	await _frames(2)
	var pickup: PSXSidePickup
	for node in current_scene.get_children():
		if node is PSXSidePickup and node.item.id == &"trail_coins": pickup = node; break
	var key := pickup.state_key
	pickup._collect(hero)
	await process_frame
	_check(psx.get_flag(key) and hero.inventory.count(&"trail_coins") == 2, "Coins update shared inventory and a once-only collection flag")
	_check(await psx.stages.complete(world, &"meadow", true), "Secret exit returns to the world map")
	_check(psx.get_flag(world.flag(&"meadow", "secret")) and not psx.get_flag(world.flag(&"meadow")), "Secret and normal exits have independent progress")
	_check(current_scene.selected == &"meadow", "Map returns to the completed stage without moving the cursor after reveal")
	_check(await current_scene.travel(Vector2.UP), "Secret exit unlocks the bonus route")
	_check(current_scene.selected == &"grove", "Secret route reaches its separate bonus stage")
	await psx.stages.enter(world, &"meadow")
	_bind()
	_check(not _has_pickup(key), "Replayed stages do not duplicate collected coins")
	await psx.stages.complete(world, &"meadow")
	_check(await current_scene.travel(Vector2.RIGHT), "Normal exit unlocks forward progression")
	hero = current_scene.get_node("Player")
	_check(psx.saves.save_slot(1, hero, "Skyseed: first route cleared").ok, "World-map progress can be saved with the shared slot system")
	var platformer_coins: int = hero.inventory.count(&"trail_coins")
	var platformer_profile: PSXSaveProfile = world.save_profile
	world = load("res://examples/run_and_gun/world.tres")
	await psx.stages.enter(world, &"meadow")
	_bind()
	await _frames(4)
	_check(hero.inventory.count(&"trail_coins") == 1 and not psx.get_flag(key), "Different primers isolate inventory and world progress in memory")
	_check(hero.preset.shooting and not hero.preset.stomp and hero.inventory.equipped(&"weapon").id == &"trail_gun", "Run and Gun starts with a firearm and independently disables stomp")
	var turret: PSXSideEnemy = current_scene.get_node("Turret")
	turret.set_physics_process(false)
	turret.position = Vector2(160, 198)
	hero.position = Vector2(90, 198)
	hero.facing = Vector2.RIGHT
	await _frames(30, {"shoot": true})
	_check(turret.dead, "Held primary fires projectiles that damage enemies")
	hero.combat.cooldown = 0
	await _frames(1, {"vertical": -1.0, "shoot": true})
	_check(hero.aim == Vector2.UP, "Stationary up aim fires vertically")
	await _frames(1, {"move": 1.0, "vertical": -1.0})
	_check(hero.aim.x > 0.6 and hero.aim.y < -0.6, "Movement and vertical input produce diagonal aim")
	hero.inventory.grant(load("res://examples/run_and_gun/spread_gun.tres"))
	hero.inventory.equip(&"weapon", &"spread_gun")
	hero.combat.cooldown = 0
	var before := _shots()
	hero.combat.tick(0, {"shoot": true})
	_check(_shots() == before + 3, "Equipped spread weapon replaces primary fire behavior")
	var hp: int = hero.health.current
	hero.health.invulnerability = 0
	hero.receive_hit(1, turret)
	hero.receive_hit(1, turret)
	_check(hero.health.current == hp - 1, "Hit invulnerability prevents repeated contact damage")
	world = load("res://examples/metroidvania/world.tres")
	await psx.stages.enter(world, &"atrium")
	_bind()
	await _frames(4)
	_check(hero.health.maximum == 6 and hero.preset.show_inventory and not current_scene.mini.visible, "Metroidvania enables inventory and keeps its room map off the HUD")
	_check(psx.get_flag(world.flag(&"atrium", "visited")) and not psx.get_flag(world.flag(&"archive", "visited")), "Exploration tracks discovered rooms without revealing all rooms")
	var route: PSXStageRoute = world.routes[1]
	_check(not world.route_open(route, psx), "Ability-gated route starts locked")
	var gate: PSXSideMarker
	for node in current_scene.get_children():
		if node is PSXSideMarker and node.required_item == &"wing_charm": gate = node
	gate._touch(hero)
	_check(not gate.pending and not psx.stages.busy, "Door rejects traversal without the exploration upgrade")
	var walker: PSXSideEnemy = current_scene.get_node("Walker")
	walker.set_physics_process(false)
	walker.position = Vector2(120, 198)
	hero.position = Vector2(90, 198)
	hero.facing = Vector2.RIGHT
	hero.combat.tick(0, {"attack": true})
	hero.combat.tick(0.02, {})
	_check(walker.hit_points == 1, "Sword damages a target only once during each swing")
	before = _shots()
	hero.equipment.use_ability()
	hero.equipment.use_ability()
	_check(_shots() == before + 1, "Projectile subweapon is independent of sword and respects its cooldown")
	var ui: Node
	for child in current_scene.get_children():
		if child.get_script() == load("res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd"): ui = child
	var event := InputEventAction.new()
	event.action = &"pf_inventory"
	event.pressed = true
	ui._input(event)
	_check(ui.screen.visible and psx.player_locked, "Metroidvania opens the shared visual inventory")
	ui._input(event)
	current_scene._toggle_map()
	_check(current_scene.map_panel.visible and psx.player_locked, "Expanded room map freezes gameplay")
	current_scene._toggle_map()
	_check(not psx.player_locked, "Closing room map restores control")
	await psx.stages.enter(world, &"laboratory")
	_bind()
	var wing: PSXSidePickup
	for node in current_scene.get_children():
		if node is PSXSidePickup and node.item.id == &"wing_charm": wing = node
	wing._collect(hero)
	while psx._item_busy: await process_frame
	await _frames(2)
	_check(hero.inventory.count(&"wing_charm") == 1 and world.route_open(route, psx), "Acquiring the upgrade unlocks the ability-gated route")
	hero.position = Vector2(90, 160)
	hero.velocity = Vector2(0, 80)
	hero.movement.coyote = 0
	hero.movement.extra_used = false
	await _frames(1, {"jump": true})
	_check(hero.velocity.y < -200 and hero.movement.extra_used, "Wing Charm enables a real second jump in midair")
	hero.velocity.y = 50
	await _frames(1, {"jump": true})
	_check(hero.velocity.y > 0, "A third jump is blocked until landing")
	await psx.stages.enter(world, &"atrium", &"from_right")
	_bind()
	_check(hero.position.x > 650 and psx.get_flag(world.flag(&"laboratory", "visited")), "Connected-room travel binds the requested return entrance")
	await _frames(6)
	_check(psx.saves.save_slot(1, hero, "Archive: wings recovered").ok, "Exploration room, upgrades, inventory and discoveries serialize")
	psx.saves.select_game(platformer_profile)
	_check(psx.item_count(&"trail_coins") == platformer_coins and psx.get_flag(key), "Switching back restores the other primer's independent session")
	var result: Dictionary = await psx.saves.load_slot(1)
	_check(result.ok and current_scene.get_script() == load("res://addons/psx_toolkit/primers/side_scroller/world_map.gd"), "A platformer save reloads into its stage map")
	_check(world.exploration, "Exploration definition remains separate from stage-map presentation")
	psx.saves.select_game(world.save_profile)
	result = await psx.saves.load_slot(1)
	_check(result.ok and current_scene.stage_id == &"atrium", "Metroidvania save returns to the connected room")
	hero = current_scene.get_node("Player")
	_check(hero.inventory.count(&"wing_charm") == 1 and psx.get_flag(world.flag(&"laboratory", "visited")), "Loaded exploration retains upgrades and discovered-room flags")
	var generated := preload("res://addons/psx_toolkit/editor/side_builder.gd").generate("res://.godot/side-generated-test", 1, true)
	_check(generated.error == OK and ResourceLoader.exists(generated.entry), "Generator produces an independent editable Run and Gun primer")
	_check(preload("res://addons/psx_toolkit/editor/side_builder.gd").generate("res://.godot/side-generated-test", 1).error == ERR_ALREADY_EXISTS, "Generator protects existing primers from overwrite")
	print("Side-scroller checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)
func _bind() -> void:
	hero = current_scene.get_node("Player")
	hero.set_physics_process(false)
	hero.release_required = false
func _frames(count: int, frame: Dictionary = {}) -> void:
	for index in count:
		await physics_frame
		hero.step(1.0 / 60.0, frame)
func _has_pickup(key: StringName) -> bool:
	for node in current_scene.get_children():
		if node is PSXSidePickup and node.state_key == key and not node.is_queued_for_deletion(): return true
	return false
func _shots() -> int:
	var count := 0
	for child in current_scene.get_children():
		if child.get_script() == load("res://addons/psx_toolkit/primers/side_scroller/projectile.gd"): count += 1
	return count
func _check(value: bool, text: String) -> void:
	checks += 1
	if value: print("PASS: ", text)
	else:
		failures += 1
		push_error("FAIL: " + text)
