extends SceneTree
var checks := 0
var failures := 0
var psx: Node
var hero: PSXRailPlayer
var world: PSXStageWorld
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX")
	psx.saves.storage_root = "user://psx-rail-tests/" + str(Time.get_ticks_usec())
	psx.item_presentation_started.connect(func(_item): psx.item_presentation.accept())
	world = load("res://examples/platformer_3d/world.tres")
	_check(world.validate().is_empty(), "Generated 3D world has valid stages and routes")
	_check(await psx.stages.enter(world, world.start), "3D primer opens the free movement world map")
	_bind()
	await _frames(8)
	_check(hero.map_mode and hero.is_on_floor(), "Map avatar has real floor collision")
	var start := hero.position
	await _frames(20, {"move": 1.0, "vertical": -1.0})
	_check(hero.position.x > start.x + 0.5 and hero.position.z < start.z - 0.5, "Map movement permits both ground axes")
	_check(Vector2(hero.velocity.x, hero.velocity.z).length() <= hero.preset.walk_speed + 0.01, "Diagonal movement does not exceed walking speed")
	hero.position = Vector3(13.3, 0.02, 0)
	await _frames(35, {"move": 1.0})
	_check(hero.position.x < 14.5 and absf(hero.velocity.x) < 0.1, "Free map movement respects perimeter walls")
	var portal: PSXRailMarker = _marker(PSXRailMarker.Kind.ENTRANCE, &"spiral")
	_check(not portal.activate(hero) and not psx.stages.busy, "Locked map entrance cannot bypass progression")
	portal = _marker(PSXRailMarker.Kind.ENTRANCE, &"windway")
	hero.position = portal.position + Vector3(0, 0.03, 0.4)
	await _frames(4)
	_check(psx.get_flag(world.flag(&"windway", "discovered")), "Walking near an entrance records its discovery")
	_check(portal.activate(hero), "Interacting with a discovered entrance begins stage travel")
	while psx.stages.busy: await process_frame
	_bind()
	await _frames(8)
	_check(not hero.map_mode and hero.rail != null and hero.is_on_floor(), "Stage player is grounded on a 3D movement rail")
	start = hero.position
	await _frames(12, {"vertical": 1.0})
	_check(Vector2(hero.position.x - start.x, hero.position.z - start.z).length() < 0.02, "Stage up/down input cannot drift off the route")
	await _frames(18, {"move": 1.0})
	_check(hero.movement.progress > 2 and hero.movement.speed > 3.5, "Stage walking accelerates along curve distance (%s, %s)" % [hero.movement.progress, hero.velocity])
	await _frames(12, {"move": 1.0, "run": true})
	_check(is_equal_approx(hero.movement.speed, hero.preset.run_speed), "Stage running reaches its configurable speed")
	_place(2)
	await _frames(4)
	await _frames(1, {"jump": true})
	_check(hero.velocity.y > 7, "Grounded jump uses real vertical physics")
	var ascent := hero.velocity.y
	await _frames(1, {"jump_up": true})
	_check(hero.velocity.y < ascent * 0.6, "Jump release shortens the ascent")
	await _frames(45)
	_check(hero.is_on_floor(), "Jump lands on the authored 3D floor")
	hero.position.y = 0.12
	hero.velocity.y = -2
	hero.movement.coyote = 0
	await _frames(1, {"jump": true})
	await _frames(6)
	_check(hero.velocity.y > 0, "Buffered jump fires after landing")
	_place(17)
	await _frames(4)
	await _frames(15, {"move": -1.0})
	_check(hero.movement.progress < 16.5 and hero.position.distance_to(hero.rail.point(hero.movement.progress)) < 0.1, "Backtracking follows the curved route without horizontal drift")
	var camera := current_scene.get_node("CameraRig") as PSXRailCamera
	var minimum_right := 1.0
	for sample in 20:
		var at := hero.rail.length() * sample / 20.0
		_place(at, 1.5)
		camera.snap()
		minimum_right = minf(minimum_right, camera.global_basis.x.dot(hero.rail.tangent(at)))
	_check(minimum_right > 0.45, "Camera keeps forward route movement toward screen right throughout Windway")
	var held := camera.global_transform
	psx.player_locked = true
	hero.position = hero.rail.point(1)
	camera._process(0.1)
	_check(camera.global_transform == held, "Transition lock holds the old camera until covered")
	psx.player_locked = false
	_place(3)
	await _frames(6)
	var enemy := get_nodes_in_group("rail_enemy")[0] as PSXRailEnemy
	enemy.set_physics_process(false)
	enemy.rail = null
	enemy.position = hero.position + Vector3.DOWN * 0.8
	hero.previous_feet = hero.position + Vector3.UP * 0.1
	hero.previous_fall = -3
	enemy._physics_process(0)
	_check(enemy.dead and hero.velocity.y > 0 and psx.get_flag(enemy.defeated_flag), "Stomping defeats enemies, bounces and persists their defeat")
	_place(3)
	await _frames(5)
	var health := hero.health.current
	hero.health.invulnerability = 0
	hero.receive_hit(1)
	hero.receive_hit(1)
	_check(hero.health.current == health - 1, "Damage invulnerability prevents repeated contact hits")
	hero.equipment.use()
	_check(hero.health.current == hero.health.maximum and hero.inventory.count(&"sky_tonic") == 1, "Shared equipped consumable heals the 3D player")
	hero.preset = hero.preset.duplicate()
	hero.preset.melee = true
	hero.preset.shooting = true
	enemy = get_nodes_in_group("rail_enemy")[1]
	enemy.set_physics_process(false)
	enemy.rail = null
	enemy.position = hero.position + hero.facing
	enemy.hit_points = 6
	hero.combat.tick(0, {"attack": true})
	hero.combat.tick(0.02, {})
	_check(enemy.hit_points == 4, "Optional sword damages a target once per swing")
	hero.inventory.equip(&"weapon", &"sky_carbine")
	hero.combat.cooldown = 0
	await _frames(35, {"shoot": true})
	_check(enemy.dead, "Optional firearm uses 3D projectiles and enemy collision")
	var before := _shots()
	hero.equipment.use_ability()
	hero.equipment.use_ability()
	_check(_shots() == before + 1, "Equipped 3D ability respects shared cooldown")
	var checkpoint := _marker(PSXRailMarker.Kind.CHECKPOINT)
	checkpoint._touch(hero)
	_place(31, -10)
	hero._die()
	while hero.dead: await process_frame
	_check(hero.global_position.distance_to(checkpoint.position + Vector3.UP * 0.05) < 0.01 and hero.health.current == hero.health.maximum, "Death resets player and camera at the checkpoint under transition cover")
	await _frames(6)
	var save := _marker(PSXRailMarker.Kind.SAVE)
	_check(save.activate(hero) and psx.saves.menu.is_open, "3D memory crystal opens the shared multi-slot menu")
	psx.saves.menu.close()
	hero.inventory.grant(load("res://examples/platformer_3d/sky_relic.tres"))
	hero.inventory.equip(&"weapon", &"sky_carbine")
	hero.health.current = 3
	var saved_position := hero.global_position
	var result: Dictionary = psx.saves.save_slot(1, hero, "Chapter 1: Skygarden memories")
	_check(result.ok, "3D player, inventory and world progress serialize successfully: " + str(result))
	if not result.ok: quit(1); return
	var data: Dictionary = psx.saves.inspect_slot(1).data
	_check(data.version == 2 and data.dimensions == 3 and data.position.size() == 3, "Version 2 save records explicit 3D positions")
	_check(data.health.current == 3 and data.health.maximum == 4 and data.inventory.sky_relic == 1 and data.chapter.contains("Skygarden"), "Save summaries retain HP, key items and chapter")
	var bad := data.duplicate(true)
	bad.position = [0, 0]
	_check(not psx.saves._validate(bad).is_empty(), "Malformed 3D vectors are rejected")
	bad = data.duplicate(true)
	bad.position = [999, 0, 999]
	_check(not psx.saves._prepare(bad).ok, "Edited rails reject incompatible saved positions before mutation")
	await psx.stages.return_to_map(world)
	result = await psx.saves.load_slot(1)
	_bind()
	_check(result.ok and hero.global_position.distance_to(saved_position) < 0.01, "Loading returns to the exact 3D stage position")
	_check(hero.health.current == 3 and hero.inventory.equipped(&"weapon").id == &"sky_carbine" and hero.inventory.count(&"sky_relic") == 1, "Loading restores health, weapon and key inventory")
	_check(get_nodes_in_group("rail_enemy").is_empty(), "Defeated enemies remain defeated after loading")
	await psx.stages.complete(world, &"windway", true)
	_bind()
	_check(hero.map_mode and hero.position.distance_to(world.node(&"windway").position_3d + Vector3(0, 0.06, 2.4)) < 0.1, "Stage return places player near its world-map entrance before reveal")
	_check(world.allowed(world.node(&"garden").required_flags, psx) and not world.allowed(world.node(&"spiral").required_flags, psx), "Secret exit unlocks the bonus independently of normal progression")
	await psx.stages.enter(world, &"windway")
	await psx.stages.complete(world, &"windway")
	_check(world.allowed(world.node(&"spiral").required_flags, psx), "Normal completion unlocks the second main stage")
	await psx.stages.enter(world, &"spiral")
	_bind()
	camera = current_scene.get_node("CameraRig")
	minimum_right = 1.0
	var first_right := Vector3.ZERO
	for sample in 30:
		var at := hero.rail.length() * sample / 30.0
		_place(at, 1.5)
		camera.snap()
		if sample == 0: first_right = camera.global_basis.x
		minimum_right = minf(minimum_right, camera.global_basis.x.dot(hero.rail.tangent(at)))
	_check(minimum_right > 0.35 and camera.global_basis.x.dot(first_right) < -0.6, "Spline camera rotates around the U-turn while preserving screen-right movement")
	var generated := preload("res://addons/psx_toolkit/editor/rail_builder.gd").generate("res://.godot/rail-generated-test", true)
	_check(generated.error == OK and ResourceLoader.exists(generated.entry), "Generator creates an independent editable 3D primer")
	_check(preload("res://addons/psx_toolkit/editor/rail_builder.gd").generate("res://.godot/rail-generated-test").error == ERR_ALREADY_EXISTS, "Generator protects existing work from overwrite")
	print("3D platformer checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)
func _bind() -> void:
	hero = current_scene.get_node("Player")
	hero.set_physics_process(false)
	hero.release_required = false
func _place(at: float, height := 0.02) -> void:
	hero.position = hero.rail.point(at) + Vector3.UP * height
	hero.movement.cancel_action()
	hero.after_spawn()
func _frames(count: int, frame: Dictionary = {}) -> void:
	for index in count:
		await physics_frame
		hero.step(1.0 / 60, frame)
func _marker(kind: int, id: StringName = &"") -> PSXRailMarker:
	for marker in get_nodes_in_group("rail_marker"):
		if marker.kind == kind and (id == &"" or marker.node_id == id): return marker
	return null
func _shots() -> int:
	var count := 0
	for child in current_scene.get_children():
		if child.get_script() == load("res://addons/psx_toolkit/primers/rail_platformer/projectile.gd"): count += 1
	return count
func _check(value: bool, description: String) -> void:
	checks += 1
	if value: print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)
