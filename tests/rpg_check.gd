extends SceneTree
var checks := 0
var failures := 0
var psx: Node
var hero: Node
var model: PSXRPGBattle
var profile: PSXRPGProfile
var folder := "res://examples/rpg_2d"
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX")
	psx.saves.storage_root = "user://psx-rpg-tests/" + str(Time.get_ticks_usec())
	profile = load(folder + "/rpg_profile.tres")
	_check(profile.validate().is_empty(), "RPG profile defines a valid editable party, rules and presentation")
	_check(await psx.rpg.enter(profile), "2D RPG enters its top-down field")
	hero = current_scene.get_node("Player")
	_check(hero.party.members.size() == 3 and hero.health.current == 102, "Party initializes distinct HP and MP pools with aggregate save health")
	_check(hero.inventory.count(&"tonic") == 5 and hero.inventory.count(&"rpg_gold") == 25, "RPG bag uses the existing shared inventory")
	_check(hero.party.stats(0).attack == 12 and hero.party.stats(1).magic == 14, "Per-member equipment changes calculated combat stats")
	hero.inventory.selected_member = 1
	_check(not hero.inventory.equip(&"weapon", &"copper_sabre"), "One weapon copy cannot be equipped by two members")
	hero.inventory.grant(load(folder + "/copper_sabre.tres"))
	_check(hero.inventory.equip(&"weapon", &"copper_sabre"), "A second owned copy permits another member to equip it")
	hero.inventory.equip(&"weapon", &"willow_staff")
	var begin: Vector2 = hero.position
	Input.action_press("pf_right"); Input.action_press("pf_up")
	for frame in 15: await physics_frame
	Input.action_release("pf_right"); Input.action_release("pf_up")
	_check(hero.position.x > begin.x + 5 and hero.position.y < begin.y - 5 and hero.velocity.length() <= profile.walk_speed_2d + 0.1, "Top-down exploration moves freely with normalized diagonal speed")
	hero.position = Vector2(210, 175)
	hero.party.members[1].hp = 1
	hero.party.sync_health()
	hero.equipment.use()
	_check(hero.party.members[1].hp == 28 and hero.inventory.count(&"tonic") == 4, "Quick consumables heal the selected party member and consume the shared stack")
	hero.party.members[1].hp = 1
	hero.equipment.cooldown = 0
	hero.inventory.consume(&"tonic", 4)
	_check(not hero.equipment.use() and hero.party.members[1].hp == 1, "An empty quick slot cannot heal for free")
	hero.inventory.grant(load(folder + "/tonic.tres"), 3)
	hero.party.rest()
	var encounter: PSXRPGEncounter = load(folder + "/encounter_0.tres")
	_check(await psx.rpg.start(hero, encounter), "Battle enters behind the shared shatter transition")
	_bind()
	_check(psx.player_locked and not psx.saves.open_menu(hero, "") and not psx.saves.save_slot(1, hero, "").ok, "Battles lock exploration and prevent checkpoint saves")
	_check(not await psx.rpg.start(hero, encounter), "Concurrent battle entry is rejected")
	_check(model.current == 0 and model.phase == PSXRPGBattle.Phase.COMMAND, "Round begins with the first living party member")
	_check(not model.submit(profile.attack, 0), "Enemy attacks reject friendly targets")
	_check(model.submit(profile.attack, 3) and model.current == 1, "Selecting a command advances to the next member")
	var ember: PSXRPGSkill = load(folder + "/skill_ember.tres")
	_check(model.can_choose(ember), "Learned magic is available with enough MP")
	_check(model.undo_command() and model.current == 0, "Undo returns to the preceding member without spending resources")
	_check(not model.can_choose(ember), "Members cannot cast another member's unlearned spell")
	model.submit(profile.guard, 0)
	var mp: int = hero.party.members[1].mp
	model.submit(ember, 3)
	model.submit(profile.attack, 4)
	_check(model.phase == PSXRPGBattle.Phase.RESOLVE and model.units[0].guard, "Commands create an initiative round and guard protects immediately")
	_check(model.queue[0].unit == 2, "Speed and equipment determine turn order")
	var expected_damage := profile.rules.amount(model.units[1].stats, model.units[3].stats, ember, false, &"fire")
	_check(expected_damage > profile.rules.amount(model.units[1].stats, model.units[3].stats, ember, false, &""), "Elemental weakness uses the replaceable damage rules")
	while model.phase == PSXRPGBattle.Phase.RESOLVE: model.resolve_next()
	_check(hero.party.members[1].mp == mp - ember.mp_cost, "Magic spends MP only when the action resolves")
	_check(not model.alive(3), "Magic damage defeats the vulnerable enemy")
	var hp: int = hero.party.members[0].hp
	model.units[0].guard = true
	_check(profile.rules.amount(model.units[4].stats, model.units[0].stats, profile.attack, true, &"") <= profile.rules.amount(model.units[4].stats, model.units[0].stats, profile.attack, false, &"") / 2 + 1, "Guard reduces incoming damage")
	await _win()
	_check(model.outcome == "victory" and psx.get_flag(&"rpg_trial_clear"), "Winning records encounter and progression flags")
	_check(hero.party.members[0].level == 2 and hero.party.members[0].xp == 20 and hero.party.skills(0).size() == 1, "Experience levels members and unlocks level-gated skills")
	_check(hero.party.members[0].hp == 46 and hero.health.maximum == 120, "Level growth updates member and aggregate maximum HP")
	var gold: int = hero.inventory.count(&"rpg_gold")
	model.grant_rewards()
	_check(hero.inventory.count(&"rpg_gold") == gold and hero.party.members[0].xp == 20, "Victory rewards cannot be granted twice")
	_check(await psx.rpg.finish() and not psx.player_locked, "Returning from battle restores field control behind a fade")
	_check(not await psx.rpg.start(hero, encounter), "Defeated non-repeatable encounter stays cleared")
	# Revive, items, reservations, MP rejection and escape use a fresh encounter.
	hero.party.members[0].hp = 0
	hero.party.members[1].hp = 28
	hero.party.members[2].hp = 10
	hero.party.sync_health()
	await psx.rpg.start(hero, load(folder + "/encounter_1.tres"))
	_bind()
	_check(model.current == 1, "Fallen party members are skipped during command selection")
	var revival: PSXItem = load(folder + "/revival_seed.tres")
	_check(model.targets(1, revival.behavior) == [0], "Revive selects only a fallen ally")
	model.submit(revival.behavior, 0, revival.id)
	var tonic: PSXItem = load(folder + "/tonic.tres")
	model.submit(tonic.behavior, 2, tonic.id)
	while model.phase == PSXRPGBattle.Phase.RESOLVE: model.resolve_next()
	_check(hero.party.members[0].hp > 0 and hero.inventory.count(&"revival_seed") == 1, "Revive restores a fallen member and consumes one item")
	_check(hero.party.members[2].hp > 10, "Battle healing targets the selected ally")
	model.current = 1
	hero.party.members[1].mp = 0
	_check(not model.can_choose(ember), "Insufficient MP disables magic")
	hero.inventory.consume(&"tonic", hero.inventory.count(&"tonic") - 1)
	model.current = 1
	model.submit(tonic.behavior, 0, tonic.id)
	_check(model.remaining(tonic.id) == 0 and not model.can_choose(tonic.behavior, tonic.id), "Queued items reserve their stack across party commands")
	model.undo_command()
	_check(model.remaining(tonic.id) == 1, "Undo releases a reserved item")
	var xp: int = hero.party.members[0].xp
	_check(model.flee() and model.outcome == "escape", "Normal encounter permits escape")
	await psx.rpg.finish()
	_check(hero.party.members[0].xp == xp and not psx.get_flag(&"rpg:defeated:trial_1"), "Escape grants no rewards and preserves the encounter")
	hero.party.rest()
	await psx.rpg.enter(profile, folder + "/sanctum.tscn")
	hero = current_scene.get_node("Player")
	_check(hero.party.members[0].level == 2 and hero.inventory.count(&"rpg_gold") == gold, "Party and bag persist between field rooms")
	await psx.rpg.start(hero, load(folder + "/boss.tres"))
	_bind()
	_check(not model.flee(), "Boss can disable escape")
	await _win()
	_check(model.outcome == "victory" and psx.get_flag(&"rpg_story_complete") and hero.inventory.count(&"star_seal") == 1, "Boss victory grants the key item and story completion")
	_check(hero.party.members[1].level == 3 and hero.party.skills(1).size() == 4, "Further levels unlock additional magic")
	await psx.rpg.finish()
	hero.inventory.selected_member = 0
	_check(hero.inventory.equip(&"weapon", &"sunblade"), "Boss equipment reward can replace a member's weapon")
	hero.party.members[1].mp = 7
	hero.party.members[2].hp = 11
	hero.party.sync_health()
	var result: Dictionary = psx.saves.save_slot(1, hero, "Chapter 1: The Starwell awakened")
	_check(result.ok, "RPG party state saves through the existing slot service: " + str(result))
	if not result.ok: _finish(); return
	var data: Dictionary = psx.saves.inspect_slot(1).data
	_check(data.game_state.rpg.members[0].equipment.weapon == "sunblade" and data.game_state.rpg.members[1].mp == 7, "Slot stores per-member gear, MP, levels and XP")
	var bad := data.duplicate(true)
	bad.game_state.rpg.members[0].level = 99
	_check(not psx.saves._prepare(bad).ok, "Incompatible party levels are rejected before load mutation")
	bad = data.duplicate(true)
	bad.game_state.rpg.members[0].hp = 999
	_check(not psx.saves._prepare(bad).ok, "Invalid member HP cannot load")
	var old_game_state: Dictionary = psx.game_state.duplicate(true)
	psx.saves.select_game(load("res://examples/platformer/save_profile.tres"))
	_check(psx.game_state.is_empty(), "Other genre profiles do not inherit RPG party state")
	psx.saves.select_game(profile.save_profile)
	_check(psx.game_state == old_game_state, "Returning to an RPG profile restores its party session")
	hero.party.rest()
	result = await psx.saves.load_slot(1)
	hero = current_scene.get_node("Player")
	_check(result.ok and current_scene.scene_file_path == folder + "/sanctum.tscn" and hero.party.members[1].mp == 7 and hero.party.members[2].hp == 11, "Loading restores the room and each member's distinct HP/MP")
	_check(hero.inventory.equipped(&"weapon").id == &"sunblade" and psx.get_flag(&"rpg_story_complete"), "Loading restores party equipment and defeated-boss progress")
	# Defeat path recovers without rewarding or saving an all-KO party.
	hero.party.members[0].hp = 1; hero.party.members[1].hp = 0; hero.party.members[2].hp = 0
	hero.party.sync_health()
	await psx.rpg.start(hero, load(folder + "/encounter_2.tres"))
	_bind()
	model.submit(profile.guard, 0)
	while model.phase == PSXRPGBattle.Phase.RESOLVE: model.resolve_next()
	_check(model.outcome == "defeat", "All party members falling ends the battle in defeat")
	await psx.rpg.finish()
	_check(hero.health.current == hero.health.maximum and not psx.get_flag(&"rpg:defeated:trial_2"), "Defeat returns to the checkpoint with a recovered party and no victory flag")
	# 3D free exploration and all three formations plus the mobile arena.
	folder = "res://examples/rpg_3d"
	profile = load(folder + "/rpg_profile.tres")
	await psx.rpg.enter(profile)
	hero = current_scene.get_node("Player")
	for frame in 10: await physics_frame
	_check(hero is PSXRPGPlayer3D and hero.is_on_floor(), "3D RPG uses real field geometry and floor collision")
	var camera := current_scene.get_node("CameraRig") as PSXRPGFieldCamera
	var position: Vector3 = hero.position
	Input.action_press("pf_right"); Input.action_press("pf_up")
	for frame in 22: await physics_frame
	Input.action_release("pf_right"); Input.action_release("pf_up")
	_check(absf(hero.position.x - position.x) > 0.5 and absf(hero.position.z - position.z) > 0.5, "3D field movement is free on both ground axes")
	hero.position = Vector3(-9, 0.05, 4); camera.snap()
	var camera_start := camera.global_position
	hero.position = Vector3(9, 0.05, -2); camera.snap()
	_check(camera.global_position.distance_to(camera_start) > 8, "Scene camera follows its authored spline as the player crosses the room")
	var camera_held := camera.global_transform
	psx.player_locked = true; hero.position.x = 0; camera._process(1)
	_check(camera.global_transform == camera_held, "Field camera stays fixed while a battle transition owns the view")
	psx.player_locked = false
	for index in 4:
		if index == 3: profile.battle_scene = load("res://tests/rpg_custom_battle.tscn")
		await psx.rpg.start(hero, load(folder + "/encounter_%d.tres" % index))
		_bind()
		if index == 3: _check(model.get_meta("custom_battle", false), "RPG profile can replace the battle controller with a custom scene")
		_check(model.layout.use_3d and model.layout.formation == (index if index < 3 else 0), "3D battle layout %d preserves its selected formation" % index)
		var view: Control = psx.rpg.ui.view
		var home: Vector3 = view.actors[0].position
		var initial_camera: Vector3 = view.camera.position
		view.play_action({"source": 0, "targets": [3], "amounts": [10], "skill": profile.attack})
		await create_timer(model.layout.action_seconds * 0.3).timeout
		_check(view.actors[0].position.distance_to(home) > 1 and view.camera.position.distance_to(initial_camera) > 0.1, "3D attack %d moves the actor and directs a camera shot" % index)
		await create_timer(model.layout.action_seconds * 0.6).timeout
		_check(view.actors[0].position.distance_to(home) < 0.01 and view.shot_blend < 0.01, "3D action returns to its formation and overview")
		model.flee()
		await psx.rpg.finish()
	profile.battle_scene = null
	for frame in 8: await physics_frame
	_check(psx.saves.save_slot(1, hero, "Chapter 1: A world of echoes").ok, "3D field saves include party and three-axis position")
	var generated := preload("res://addons/psx_toolkit/editor/rpg_builder.gd").generate("res://.godot/rpg-generated-test", true, true)
	_check(generated.error == OK and ResourceLoader.exists(generated.entry), "Generator creates an independent editable 3D RPG")
	_check(preload("res://addons/psx_toolkit/editor/rpg_builder.gd").generate("res://.godot/rpg-generated-test", true).error == ERR_ALREADY_EXISTS, "RPG generator protects an existing game's files")
	_finish()
func _bind() -> void:
	model = psx.rpg.battle
	psx.rpg.ui.set_process(false)
func _win() -> void:
	for step in 150:
		if model.phase == PSXRPGBattle.Phase.RESULT: return
		if model.phase == PSXRPGBattle.Phase.RESOLVE: model.resolve_next(); continue
		var chosen: PSXRPGSkill = model.profile.attack
		for skill in model.party.skills(model.current):
			if skill.effect == PSXRPGSkill.Effect.DAMAGE and model.can_choose(skill): chosen = skill; break
		var targets := model.targets(model.current, chosen)
		if not targets.is_empty(): model.submit(chosen, targets[0])
	_check(false, "Battle exceeded the test round limit")
func _finish() -> void:
	print("RPG checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)
func _check(value: bool, description: String) -> void:
	checks += 1
	if value: print("PASS: ", description)
	else: failures += 1; push_error("FAIL: " + description)
