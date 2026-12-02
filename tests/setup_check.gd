extends SceneTree
const BUILDER = preload("res://addons/psx_toolkit/editor/game_builder.gd")
const ITEMS = preload("res://addons/psx_toolkit/editor/item_library.gd")
var checks := 0
var failures := 0
var psx: Node
var games := {}
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX"); psx.saves.storage_root = "user://setup-check/" + str(Time.get_ticks_usec())
	var root_folder := "res://.godot/setup-check-" + str(Time.get_ticks_usec())
	for genre in PSXGameDefinition.GENRES:
		var result: Dictionary = BUILDER.create_game("Test " + genre, genre, root_folder + "/" + genre, {"inventory": true, "camera": 1, "formation": 1})
		_check(result.error == OK, genre + " wizard creates an independent game")
		if result.error != OK: continue
		var game: PSXGameDefinition = result.game; games[genre] = game
		_check(game.resource_path == game.folder + "/game.tres", genre + " returns a persistent game definition")
		if game.is_side() or genre == "platformer_3d":
			var world: PSXStageWorld = load(game.content_folder + "/world.tres")
			_check(world.nodes.size() == (1 if world.exploration else 2) and world.validate().is_empty(), genre + " cleared game excludes demo stages from its world")
		if game.is_rpg() or game.is_session() or genre in ["survival_horror", "action_rpg", "roam_platformer", "stealth_shooter", "action_3d", "fps", "shmup", "brawler", "dungeon"]:
			var profile: Resource = load(game.content_folder + "/rpg_profile.tres" if game.is_rpg() and genre != "tactics" else game.combat_profile_path())
			_check(profile.entry_scene == game.entry_scene, genre + " restart profile uses the new game's entry room")
		_check(game.player_settings.validate().is_empty(), genre + " defaults have valid starting items and movement")
		game.player_settings.maximum_health = 30; game.player_settings.starting_health = 13
		if game.is_rpg(): game.player_settings.party_starting_health.assign([5])
		if genre not in ["survival_horror", "action_rpg", "shmup"] and not game.is_rpg() and not game.is_session(): game.player_settings.jump_height = 2 if game.is_3d() else 45
		ResourceSaver.save(game.player_settings, game.player_settings.resource_path)
		change_scene_to_file(game.entry_scene); await scene_changed
		for frame in 12: await physics_frame
		var hero := current_scene.get_node("Player")
		var manager := current_scene.get_node("PlayerManager") as PSXPlayerManager
		_check(manager != null and manager.settings == game.player_settings, genre + " room contains the shared PlayerManager")
		_check(hero.inventory.count(game.player_settings.starting_items[0].id) > 0, genre + " starting inventory is granted through existing service")
		if game.is_rpg(): _check(hero.party.members[0].hp == 5, genre + " applies starting party health")
		else: _check(hero.health.current == 13 and hero.health.maximum == 30, genre + " manager controls starting and maximum health")
		if not game.is_session(): _check(is_equal_approx(float(hero.movement.walk_speed if hero is PSXAdventurePlayer else (hero.preset.walk_speed if hero is PSXSidePlayer or hero is PSXRailPlayer else (hero.profile.walk_speed_2d if hero is PSXRPGPlayer2D else (hero.profile.walk_speed_3d if hero is PSXRPGPlayer3D else hero.profile.walk_speed)))), game.player_settings.walk_speed), genre + " manager configures movement")
		var names: Array[String] = []
		for property in manager.get_property_list():
			if property.usage & PROPERTY_USAGE_EDITOR: names.append(property.name)
		_check(("jump_height" in names) == (genre not in ["survival_horror", "action_rpg", "shmup"] and not game.is_rpg() and not game.is_session()), genre + " Inspector exposes only relevant jump settings")
		_check("starting_items" in names and "starting_quantities" in names, genre + " Inspector exposes starting inventory")
		if genre == "survival_horror": _check(hero.combat_view == 1, "Wizard shoulder-camera choice drives horror combat")
		if genre == "fps":
			_check("field_of_view" in names and "mouse_sensitivity" in names and "look_speed" in names, "FPS Inspector exposes camera and mouse/controller sensitivity")
			manager.set("field_of_view", 95.0); manager.set("mouse_sensitivity", 0.005); manager.apply_settings(hero); hero.cameras.track(0)
			_check(hero.cameras.shoulder.fov == 95 and hero.profile.mouse_sensitivity == 0.005, "FPS PlayerManager settings drive the actual camera and input")
		if game.is_rpg() and genre != "tactics": _check(hero.profile.layout.formation == 1, genre + " wizard battle presentation is assigned")
		if genre == "metroidvania":
			_check(not current_scene.mini.visible and not current_scene.map_panel.visible, "Metroidvania starts with no HUD minimap or open map")
			_check(InputMap.action_get_events("pf_map").any(func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_BACK), "Metroidvania maps Select/Back to the map")
			_check(InputMap.action_get_events("pf_inventory").any(func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START), "Inventory moves to Start without sharing the map button")
			current_scene._toggle_map(); _check(current_scene.map_panel.visible and psx.player_locked, "Map opens full-screen and freezes gameplay"); current_scene._toggle_map()
			_check(current_scene.map_view.visible_rooms().size() == 1, "Map reveals only visited rooms")
		var duplicate: Dictionary = BUILDER.create_game("Duplicate", genre, game.folder)
		_check(duplicate.error == ERR_ALREADY_EXISTS, genre + " setup refuses to replace an existing folder")
		current_scene.queue_free(); await process_frame
	var game: PSXGameDefinition = games.survival_horror
	var blade := ITEMS.save_item(games.dungeon, {"id": "custom_blade", "name": "Custom Blade", "type": "Weapon", "attack": 31, "range": 2.5, "stamina_cost": 15})
	_check(blade.ok and blade.item.behavior is PSXDungeonWeapon and blade.item.behavior.stamina_cost == 15 and blade.item.behavior.magazine_size == 0, "Dungeon item designer builds melee weapons with stamina costs")
	var spell := ITEMS.save_item(games.dungeon, {"id": "custom_spell", "name": "Custom Spell", "type": "Ability", "attack": 42, "mana_cost": 11})
	_check(spell.ok and spell.item.behavior is PSXDungeonSpell and spell.item.behavior.mana_cost == 11, "Dungeon designer creates equippable spells")
	spell.item.behavior.projectile_speed = 17; var spell_draft := ITEMS.describe(spell.item); spell_draft.attack = 50
	var spell_edit := ITEMS.save_item(games.dungeon, spell_draft, spell.path)
	_check(spell_edit.ok and spell_edit.item.behavior.damage == 50 and spell_edit.item.behavior.projectile_speed == 17, "Editing spell damage preserves advanced projectile customization")
	var mana := ITEMS.save_item(games.dungeon, {"id": "custom_mana", "name": "Mana Potion", "type": "Consumable", "effect": 2, "amount": 14})
	_check(mana.ok and mana.item.behavior is PSXDungeonRestore and mana.item.behavior.amount == 14, "Dungeon designer creates mana restoration consumables")
	var cannon := ITEMS.save_item(games.shmup, {"id": "custom_cannon", "name": "Cannon", "type": "Weapon", "attack": 4})
	_check(cannon.ok and cannon.item.behavior is PSXSideWeapon and cannon.item.behavior.mode == PSXSideWeapon.Mode.GUN, "Shooter designer creates compatible projectile weapons")
	var fist := ITEMS.save_item(games.brawler, {"id": "custom_fist", "name": "Gloves", "type": "Weapon", "attack": 9, "range": 38})
	_check(fist.ok and fist.item.behavior.reach == 38, "Brawler designer exposes melee damage and reach")
	for arcade_genre in ["shmup", "brawler"]:
		var extra := BUILDER.add_room(games[arcade_genre]); var added_room: Node = load(extra.path).instantiate()
		_check(extra.error == OK and added_room.stage_id == &"room_2" and added_room.get_node_or_null("Entry") != null, arcade_genre + " added room has its own stage ID and spawn")
		added_room.free()
	for genre in ["platformer", "platformer_3d"]:
		var generated: Dictionary = BUILDER.create_game("Shooter", genre, root_folder + "/" + genre + "_shooter", {"shooting": true, "melee": false})
		_check(generated.error == OK and generated.game.player_settings.starting_items.any(func(item): return item.behavior is PSXSideWeapon and item.behavior.mode == PSXSideWeapon.Mode.GUN), genre + " projectile setup equips a compatible starting weapon")
	var data := {"id": "test_tonic", "name": "Health Tonic", "type": "Consumable", "effect": 0, "amount": 7, "icon": "res://addons/psx_toolkit/primers/action_adventure/art/herb.svg", "stack_limit": 5}
	var item_result: Dictionary = ITEMS.save_item(game, data)
	_check(item_result.ok and item_result.item.icon is Texture2D and item_result.item.behavior.healing == 7, "Item creator saves icons, type and usable healing amount")
	_check(not ITEMS.save_item(game, data).ok, "Item creator rejects duplicate IDs")
	_check(ITEMS.add_starting(game, item_result.item, 2).ok, "Item designer adds a saved item to PlayerManager starting inventory")
	_check(not ITEMS.add_starting(game, item_result.item, 8).ok, "Starting inventory rejects stacks beyond the game's limit")
	psx.saves.select_game(load(games.adventure.content_folder + "/save_profile.tres"))
	# Reset only this test game's session for a fresh start, as a new process would.
	psx.saves._game_sessions.erase((load(game.content_folder + "/save_profile.tres") as PSXSaveProfile).game_id)
	change_scene_to_file(game.entry_scene); await scene_changed
	for frame in 12: await physics_frame
	var hero := current_scene.get_node("Player")
	_check(hero.inventory.count(&"test_tonic") == 2, "New game receives an item created through the designer")
	hero.health.current = 10
	_check(item_result.item.behavior.use(hero) and hero.health.current == 17 and hero.inventory.count(&"test_tonic") == 1, "Designed consumable heals its configured amount and consumes one")
	var armor: Dictionary = ITEMS.save_item(game, {"id": "test_armor", "name": "Vest", "type": "Armor", "defense": 4})
	hero.inventory.grant(armor.item); hero.inventory.equip(&"armor", armor.item.id); hero.health.invulnerability = 0; hero.receive_hit(9)
	_check(hero.health.current == 12, "Designed armor reduces actual incoming damage")
	var gun: Dictionary = ITEMS.save_item(game, {"id": "test_weapon", "name": "Pistol", "type": "Weapon", "attack": 18, "rate": 0.2, "range": 25, "ammo": "handgun_ammo"})
	_check(gun.item.behavior is PSXHorrorWeapon and gun.item.behavior.damage == 18 and gun.item.behavior.ammunition == &"handgun_ammo", "Weapon creator uses this game's combat behavior and attack stats")
	var rpg_item: Dictionary = ITEMS.save_item(games.rpg_2d, {"id": "test_ether", "name": "Ether", "type": "Consumable", "effect": 1, "amount": 9})
	_check(rpg_item.item.behavior is PSXRPGSkill and rpg_item.item.behavior.effect == PSXRPGSkill.Effect.RESTORE_MP, "RPG consumables use the party-aware mana effect")
	var rpg_gear: Dictionary = ITEMS.save_item(games.rpg_3d, {"id": "test_sword", "name": "Sword", "type": "Weapon", "attack": 8, "magic": 2, "speed": 1})
	_check(rpg_gear.item.behavior is PSXRPGGear and rpg_gear.item.behavior.attack == 8, "RPG weapons use party equipment stats")
	var spread_path: String = games.run_and_gun.content_folder + "/spread_gun.tres"
	var fps_weapon := ITEMS.save_item(games.fps, {"id": "test_rifle", "name": "Test Rifle", "type": "Weapon", "attack": 24, "magazine": 18, "reload_seconds": 0.8, "ammo": "rounds"})
	_check(fps_weapon.ok and fps_weapon.item.behavior is PSXFPSWeapon and fps_weapon.item.behavior.magazine_size == 18 and fps_weapon.item.behavior.reload_seconds == 0.8, "FPS item designer builds configurable magazine weapons")
	var spread: PSXItem = load(spread_path)
	var draft := ITEMS.describe(spread); draft.attack = 5
	var edited := ITEMS.save_item(games.run_and_gun, draft, spread_path)
	_check(edited.ok and spread.behavior.damage == 5 and spread.behavior.projectile_count == 3, "Editing weapon stats retains advanced spread settings")
	data.effect = 1
	var changed := ITEMS.save_item(game, data, item_result.path)
	_check(changed.ok and changed.item.behavior is PSXMaxHealthAction, "Consumable designer can change a standard use effect")
	_check(changed.item.behavior.use(hero) and hero.health.maximum == 37 and hero.health.current == 19, "Maximum-health consumable increases health by its configured amount")
	var pickup := Area3D.new(); pickup.set_script(load("res://addons/psx_toolkit/runtime/item_pickup.gd")); pickup.item = changed.item; pickup.state_key = &"designed_pickup"; current_scene.add_child(pickup)
	pickup._collect(hero); pickup._collect(hero)
	_check(hero.inventory.count(changed.item.id) == 1 and psx.get_flag(&"designed_pickup"), "Placed item pickup grants once and records collection progress")
	await process_frame
	var blocked := Area3D.new(); blocked.set_script(load("res://addons/psx_toolkit/runtime/item_pickup.gd")); blocked.item = changed.item; blocked.quantity = 6; blocked.state_key = &"blocked_pickup"; current_scene.add_child(blocked); blocked._collect(hero)
	_check(not blocked.taken and not psx.get_flag(&"blocked_pickup"), "Pickup remains available when its stack cannot fit")
	blocked.queue_free()
	_check(psx.saves.save_slot(1, hero, "Designed items").ok, "Generated game saves designer items and increased maximum health")
	hero.inventory.consume(changed.item.id); hero.health.current = 1
	var restored: Dictionary = await psx.saves.load_slot(1)
	hero = current_scene.get_node("Player")
	_check(restored.ok and hero.inventory.count(changed.item.id) == 1 and hero.health.maximum == 37 and hero.health.current == 19 and hero.inventory.equipped(&"armor").id == &"test_armor", "Load restores designed items, armor and health instead of resetting PlayerManager defaults")
	var map_script = load("res://addons/psx_toolkit/primers/side_scroller/minimap.gd")
	_check(map_script.doorway(Rect2i(0, 2, 6, 2), Rect2i(6, 2, 6, 2)).size() == 2, "Adjacent rooms have a doorway along their shared wall")
	_check(map_script.doorway(Rect2i(0, 2, 6, 2), Rect2i(8, 2, 6, 2)).is_empty(), "Separated rooms do not invent a connecting doorway")
	var added: Dictionary = BUILDER.add_room(game)
	var room: Node = load(added.path).instantiate()
	_check(added.error == OK and room.get_node("PlayerManager").settings == game.player_settings and room.get_node_or_null("Cameras") != null, "Add room preserves the game's manager, player and cameras")
	room.free()
	current_scene.queue_free(); await process_frame; await process_frame
	print("Setup checks: %d passed, %d failed" % [checks - failures, failures]); quit(0 if failures == 0 else 1)
func _check(value: bool, text: String) -> void:
	checks += 1
	if value: print("PASS: ", text)
	else: failures += 1; push_error("FAIL: " + text)


