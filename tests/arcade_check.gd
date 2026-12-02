extends SceneTree
var psx: Node
var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func frames(n: int) -> void:
	for i in n: await physics_frame
func check(value: bool, label: String) -> void:
	checks += 1
	if value: print("PASS: ", label)
	else: failures += 1; push_error("FAIL: " + label)
func run() -> void:
	psx = root.get_node("PSX"); psx.saves.storage_root = "user://arcade-check/" + str(Time.get_ticks_usec())
	change_scene_to_file("res://examples/shmup/channel.tscn"); await scene_changed; await frames(4)
	var ship: PSXShmupPlayer = current_scene.get_node("Player"); ship.health.vulnerable = false
	check(ship.inventory.count(&"score") == 0 and ship.state().lives == 3, "Ship starts with zero score and three lives")
	check(not psx.saves.save_slot(1, ship, "Combat").ok, "Active shooter stage rejects mid-wave saves")
	var at := ship.position; Input.action_press("pf_right"); await frames(12); Input.action_release("pf_right")
	check(ship.position.x > at.x + 20, "Ship movement uses remappable input")
	current_scene.set_physics_process(false)
	ship.state().power = 2; ship.shot_clock = 0; check(ship.shoot() and get_nodes_in_group("shmup_bullet").size() == 3, "Power upgrade produces three shots")
	for shot in get_nodes_in_group("shmup_bullet"): shot.queue_free()
	await frames(2)
	ship.profile.vertical = true; ship.shot_clock = 0; ship.shoot()
	check(get_nodes_in_group("shmup_bullet")[1].direction.y < -0.99 and current_scene.orient(Vector2(55,120)).y > 200, "Vertical preset rotates spawn layout and firing direction")
	ship.profile.vertical = false
	for shot in get_nodes_in_group("shmup_bullet"): shot.queue_free()
	await frames(2)
	var enemy := preload("res://addons/psx_toolkit/primers/shmup/enemy.gd").new(); enemy.definition = PSXShmupWave.new(); enemy.definition.drops_power = true; enemy.key = &"test:ship"; enemy.position = ship.position + Vector2(40,0); current_scene.add_child(enemy); enemy.set_physics_process(false)
	current_scene.spawn_shot(ship.position, Vector2.RIGHT, false, 1, 1000); await frames(4)
	check(enemy.health == 2, "Fast player projectile uses swept collision against enemies")
	for pattern in [0,1,2]:
		for shot in get_nodes_in_group("shmup_bullet"): shot.queue_free()
		await frames(2); enemy.definition.pattern = pattern; enemy.fire()
		check(get_nodes_in_group("shmup_bullet").size() == [1,3,10][pattern], "Enemy pattern %d emits the expected projectile formation" % pattern)
	for shot in get_nodes_in_group("shmup_bullet"): shot.queue_free()
	await frames(2)
	current_scene.spawn_shot(ship.position + Vector2(1,0), Vector2.RIGHT, true, 1, 0)
	var bombs := ship.inventory.count(&"bomb"); check(ship.bomb() and ship.inventory.count(&"bomb") == bombs - 1, "Bomb consumes one charge and damages enemies")
	await frames(2)
	check(get_nodes_in_group("shmup_bullet").all(func(s): return not s.hostile) and psx.get_flag(&"test:ship") and ship.inventory.count(&"score") == 100, "Bomb clears hostile shots and awards score once")
	ship.health.vulnerable = true; ship.health.invulnerability = 0; ship.receive_hit(99)
	check(not ship.dead and ship.state().lives == 2 and ship.health.current == ship.health.maximum and ship.state().power == 1, "Losing a ship spends a life, downgrades power and respawns safely")
	ship.health.vulnerable = false; current_scene.elapsed = 100; current_scene._physics_process(0)
	for target in get_nodes_in_group("shmup_enemy"): target.receive_hit(999, ship)
	await frames(2); current_scene._physics_process(0)
	check(current_scene.cleared and psx.get_flag(current_scene.clear_key()), "Defeating all scheduled waves clears the stage")
	current_scene.get_node("HUD").toggle_pause(); current_scene.get_node("HUD").toggle_pause()
	check(current_scene.get_node("HUD").panel.visible and current_scene.get_node("HUD").content.get_child(0).text == "STAGE CLEAR", "Closing pause after victory restores Continue and Save actions")
	var score := ship.inventory.count(&"score")
	check(psx.saves.save_slot(1, ship, "Channel cleared").ok, "Stage-clear checkpoint saves score, inventory and lives")
	ship.state().lives = 1; ship.state().power = 0
	var loaded: Dictionary = await psx.saves.load_slot(1); await frames(3); ship = current_scene.get_node("Player")
	check(loaded.ok and ship.state().lives == 2 and ship.state().power == 1 and ship.inventory.count(&"score") == score and current_scene.cleared, "Shooter load restores upgrades and completed stage")
	await psx.enter_adventure_room(current_scene.next_scene, ship.profile.transition); await frames(3); ship = current_scene.get_node("Player")
	check(current_scene.name == "Citadel" and ship.state().lives == 2 and ship.inventory.count(&"score") == score, "Second shooter stage retains score and remaining lives")
	change_scene_to_file("res://examples/brawler/docks.tscn"); await scene_changed; await frames(4)
	var hero: PSXBrawlerPlayer = current_scene.get_node("Player"); hero.health.vulnerable = false
	var arena: Node = current_scene.get_node("Encounter0"); hero.position = Vector2(200,175); await frames(2)
	for target in get_nodes_in_group("brawler_enemy"): target.set_physics_process(false)
	check(arena.active and not current_scene.can_save(), "Entering a brawler encounter locks progression and saves")
	hero.position.x = 480; await frames(2); check(hero.position.x <= arena.end_x, "Encounter gate keeps player inside combat area")
	var target: PSXBrawlerEnemy = arena.get_node("Enemy0"); target.current = 100; hero.position = Vector2(230,175); target.position = Vector2(250,205); hero.facing = Vector2.RIGHT
	hero.combat.cooldown = 0; hero.combat.attack(); check(target.current == 100, "Melee respects lane depth")
	target.position.y = 175; hero.combat.cancel_action()
	for hit in 3: hero.combat.cooldown = 0; hero.combat.attack()
	check(target.current == 78, "Three-hit combo applies a stronger finisher")
	hero.combat.cooldown = 0; hero.combat.combo = 0; hero.height = 20; hero.combat.attack(); hero.height = 0
	check(target.current == 70, "Airborne attack becomes a jump kick")
	hero.combat.cooldown = 0; check(hero.combat.grab() and target.held_by == hero, "Grab holds a nearby non-boss enemy")
	hero.combat.cooldown = 0; check(hero.combat.attack() and target.thrown > 0 and target.held_by == null and target.current == 58, "Attacking while holding throws the enemy")
	var other: PSXBrawlerEnemy = arena.get_node("Enemy1"); other.position = target.position + Vector2(10,0); var hp := other.current; target._physics_process(0.01)
	check(other.current == hp - 10, "Thrown enemy damages another enemy once")
	hero.combat.cooldown = 0; hp = hero.health.current; check(hero.combat.special() and hero.health.current == hp - 2, "Crowd special trades health for area damage")
	var crate: Node = current_scene.get_node("SupplyCrate"); var food := hero.inventory.count(&"food"); crate.receive_hit(99, hero); crate.receive_hit(99, hero)
	check(hero.inventory.count(&"food") == food + 1, "Breakable prop awards its item only once")
	for opponent in get_nodes_in_group("brawler_enemy"): opponent.receive_hit(999, hero)
	await frames(2); hero.position.x = 650; await frames(2)
	check(arena.cleared and current_scene.get_node("Encounter1").cleared, "Cleared encounters open their gates and persist flags")
	hero.position.x = 950; await frames(3)
	check(current_scene.cleared and psx.saves.save_slot(1, hero, "Docks cleared").ok, "Brawler stage clear is a save checkpoint")
	loaded = await psx.saves.load_slot(1); await frames(3); hero = current_scene.get_node("Player")
	check(loaded.ok and current_scene.cleared and not current_scene.get_node("SupplyCrate").visible, "Loading restores defeated enemies, broken props and stage progress")
	await psx.enter_adventure_room(current_scene.next_scene, hero.profile.transition); await frames(3); hero = current_scene.get_node("Player")
	check(current_scene.name == "Foundry" and get_nodes_in_group("brawler_enemy").any(func(e): return e.boss), "Second brawler stage includes its boss encounter")
	current_scene.get_node("HUD").toggle_pause(); check(psx.player_locked and not hero.combat.attack(), "Pause locks brawler combat"); current_scene.get_node("HUD").toggle_pause()
	current_scene.queue_free(); await process_frame
	print("Arcade checks: %d passed, %d failed" % [checks-failures, failures]); quit(0 if failures == 0 else 1)
