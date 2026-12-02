extends SceneTree
var psx: Node
var hero: PSXDungeonPlayer
var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func frames(n: int) -> void:
	for i in n: await physics_frame
func check(value: bool, label: String) -> void:
	checks += 1
	if value: print("PASS: ", label)
	else: failures += 1; push_error("FAIL: " + label)
func face(at: Vector3) -> void:
	var offset := at - hero.cameras.shoulder.global_position
	hero.cameras.yaw = atan2(offset.x, offset.z); hero.cameras.pitch = atan2(offset.y, Vector2(offset.x, offset.z).length()); hero.cameras.track(0)
func run() -> void:
	psx = root.get_node("PSX"); psx.saves.storage_root = "user://dungeon-check/" + str(Time.get_ticks_usec())
	change_scene_to_file("res://examples/dungeon/vestibule.tscn"); await scene_changed; await frames(8)
	hero = current_scene.get_node("Player"); hero.health.vulnerable = false
	var enemy: PSXDungeonEnemy = current_scene.get_node("Sentinel"); enemy.set_physics_process(false)
	check(hero.state().mana == 30 and hero.inventory.equipped(&"ability").behavior is PSXDungeonSpell, "Dungeon starts with mana and an equipped spell")
	var start := hero.position; Input.action_press("sh_right"); await frames(12); Input.action_release("sh_right"); check(hero.position.x > start.x + 0.3, "Dungeon supports free first-person movement")
	hero.position = Vector3(0,0.02,5); enemy.position = Vector3(0,0.02,3); hero.after_spawn(); await frames(3); face(enemy.position + Vector3.UP)
	hero.state().stamina = 100; hero.combat.cooldown = 0; check(hero.combat.fire() and enemy.current == 37 and hero.state().stamina == 80, "Melee hits nearby enemy and consumes stamina")
	var wall := StaticBody3D.new(); wall.position = Vector3(0,1.5,4); preload("res://addons/psx_toolkit/editor/rail_builder.gd")._shape(wall, Vector3(4,3,0.2)); current_scene.add_child(wall); await frames(3); hero.combat.cooldown = 0
	check(hero.combat.fire() and enemy.current == 37, "Melee cannot pass through solid walls"); wall.queue_free(); await frames(3)
	hero.combat.cooldown = 0; hero.state().stamina = 0; check(not hero.combat.fire(), "Exhaustion prevents melee attacks")
	hero.regen_wait = 0; await frames(15); check(hero.state().stamina > 4, "Stamina regenerates when not blocking")
	hero.health.vulnerable = true; hero.health.invulnerability = 0; hero.health.current = 80; hero.state().stamina = 100; hero.aiming = true; hero.facing = Vector3.FORWARD
	check(hero.receive_hit(10, enemy) and hero.health.current == 77 and hero.state().stamina == 88, "Directional block reduces frontal damage and spends stamina")
	enemy.position.z = 7; hero.health.invulnerability = 0; hero.receive_hit(10, enemy); check(hero.health.current == 67, "Shield does not block attacks from behind")
	hero.aiming = false; hero.health.vulnerable = false; enemy.position = Vector3(0,0.02,1); await frames(3); face(enemy.position + Vector3.UP)
	hero.state().mana = 30; check(hero.equipment.use_ability() and hero.state().mana == 24, "Equipped spell consumes configured mana"); await frames(30)
	check(enemy.current == 12, "Spell projectile travels through the room and damages its target")
	hero.spell_clock = 0; hero.state().mana = 0; check(not hero.cast_spell(hero.inventory.equipped(&"ability").behavior), "Insufficient mana rejects casting")
	var ether: PSXItem = load("res://examples/dungeon/ether.tres"); check(ether.behavior.use(hero) and hero.state().mana == 20 and hero.inventory.count(&"ether") == 1, "Mana consumable restores mana and spends one item")
	enemy.receive_hit(999, hero); var xp: int = hero.state().xp; enemy.receive_hit(999, hero); check(xp == 20 and hero.state().xp == xp, "Defeating an enemy grants experience only once")
	check(not current_scene.get_node("Exit").activate(hero), "Crypt entrance requires its key")
	check(not current_scene.get_node("SecretMail").activate(hero), "Secret reward remains locked before puzzle completion")
	current_scene.get_node("SecretLever").activate(hero); await frames(2)
	check(not current_scene.get_node("SecretWall").visible and current_scene.get_node("SecretWall").collision_layer == 0, "Puzzle opens the visible wall and physical collision")
	check(current_scene.get_node("SecretMail").activate(hero) and hero.inventory.equip(&"armor", &"mail"), "Secret armor uses the shared inventory")
	current_scene.get_node("Frost").activate(hero); hero.cycle_weapon(1); check(hero.inventory.equipped(&"ability").id == &"frost", "Spell cycling selects another owned ability")
	current_scene.get_node("Key").activate(hero); current_scene.get_node("Exit").activate(hero)
	while psx.player_locked: await process_frame
	await frames(4); hero = current_scene.get_node("Player"); hero.health.vulnerable = false
	check(current_scene.name == "Crypt" and hero.state().mana == 20 and hero.inventory.equipped(&"ability").id == &"frost", "Room travel preserves mana and equipped spell")
	for opponent in get_nodes_in_group("sh_enemy"): opponent.set_physics_process(false)
	check(not current_scene.get_node("Relic").activate(hero), "Boss guards the dungeon objective")
	current_scene.get_node("CryptKnight").receive_hit(999, hero); current_scene.get_node("Guardian").receive_hit(999, hero)
	check(hero.state().level == 2 and hero.health.maximum == 85 and hero.maximum_mana() == 35, "Experience levels increase maximum health and mana")
	check(current_scene.get_node("Relic").activate(hero), "Defeated boss unlocks the relic")
	hero.state().mana = 17; hero.health.current = 42
	await frames(12); var save_result: Dictionary = psx.saves.save_slot(1, hero, "Chapter 1: Relic recovered"); print("Save result: ", save_result); check(save_result.ok, "Dungeon uses shared multi-slot saves")
	hero.state().mana = 1; hero.state().level = 1; hero.health.current = 1
	var restored: Dictionary = await psx.saves.load_slot(1); await frames(12); hero = current_scene.get_node("Player")
	check(restored.ok and hero.state().mana == 17 and hero.state().level == 2 and hero.health.current == 42 and hero.health.maximum == 85, "Load restores dungeon progression and current resources")
	check(current_scene.get_node("Guardian").current == 0 and hero.inventory.count(&"relic") == 1, "Load preserves boss defeat and objective item")
	current_scene.get_node("Exit").activate(hero)
	while psx.player_locked: await process_frame
	await frames(12); hero = current_scene.get_node("Player")
	check(current_scene.get_node("Altar").activate(hero) and psx.get_flag(&"dungeon:complete"), "Returning relic completes the two-room dungeon")
	check(current_scene.get_node("Shrine").activate(hero) and psx.saves.menu.is_open, "Memory shrine opens save-slot menu"); psx.saves.menu.close()
	current_scene.queue_free(); await process_frame
	print("Dungeon checks: %d passed, %d failed" % [checks-failures, failures]); quit(0 if failures == 0 else 1)

