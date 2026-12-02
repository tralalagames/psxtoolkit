@tool
extends RefCounted
const BASE := "res://addons/psx_toolkit/primers/action_3d/"
const HORROR = preload("res://addons/psx_toolkit/editor/horror_builder.gd")
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
const BOX = preload("res://addons/psx_toolkit/editor/rail_builder.gd")
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
static func generate(folder: String, overwrite := false) -> Dictionary:
	if FileAccess.file_exists(folder + "/action_profile.tres") and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var items := {}
	for row in [["buster", "Pulse buster", 3, 1, "bow"], ["buster_mk2", "Twin-core buster", 3, 1, "bow"], ["repair", "Repair pack", 1, 0, "herb"], ["shards", "Energy shards", 2, 0, "coin"], ["relay_cell", "Relay cell", 0, 0, "spark"], ["ruin_core", "Ancient core", 0, 0, "key"]]:
		var item := PSXItem.new(); item.id = row[0]; item.display_name = row[1]; item.category = row[2]; item.equipment_kind = row[3]; item.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/" + row[4] + ".svg")
		if item.equipment_kind == PSXItem.EquipmentKind.WEAPON:
			var gun := PSXHorrorWeapon.new(); gun.ammunition = &""; gun.automatic = true; gun.damage = 12 if item.id == &"buster" else 22; gun.fire_interval = 0.22; gun.tracer_color = Color("83e1f1"); item.behavior = gun
			item.description = "Unlimited energy. Fire while moving. Hold focus for a closer aim view."
		elif item.id == &"repair":
			var action := PSXAdventureHealAction.new(); action.item_id = item.id; action.title = item.display_name; action.healing = 40; item.behavior = action; item.description = "Restores 40 HP. Equip or use from the inventory."
		elif item.id == &"shards": item.description = "Trade 20 shards for a buster upgrade at the plaza workshop."
		elif item.id == &"relay_cell": item.description = "Power the relay to enter the ruins. Jump up the west platforms to retrieve it."
		else: item.description = "Recovered from the ruin guardian. Return it to the plaza terminal."
		error |= ResourceSaver.save(item, folder + "/" + row[0] + ".tres"); items[row[0]] = load(folder + "/" + row[0] + ".tres")
	var profile := PSXAction3DProfile.new(); profile.combat_view = 1; profile.allow_view_switch = false; profile.walk_speed = 4.5; profile.run_multiplier = 1.4; profile.inventory_capacity = 24; profile.stack_limits = {"shards": 99999, "repair": 9}; profile.starting_items.assign([items.buster, items.repair]); profile.starting_quantities.assign([1, 3])
	if ResourceLoader.exists("res://examples/timeline/workshop.tscn"): profile.menu_scene = "res://examples/timeline/workshop.tscn"; profile.menu_caption = "Return to workshop"
	var controls: PSXSideControls = preload("res://addons/psx_toolkit/primers/survival_horror/controls.gd").create()
	for binding in controls.bindings:
		if binding.action == &"sh_interact": binding.button = JOY_BUTTON_X
		if binding.action == &"sh_view": binding.title = "Recenter camera"
	for row in [["sh_jump", "Jump", KEY_SPACE, KEY_K, JOY_BUTTON_A], ["sh_pause", "Pause", KEY_ESCAPE, KEY_NONE, JOY_BUTTON_START]]:
		var binding := PSXAdventureBinding.new(); binding.action = row[0]; binding.title = row[1]; binding.key = row[2]; binding.alternate_key = row[3]; binding.button = row[4]; controls.bindings.append(binding)
	error |= ResourceSaver.save(controls, folder + "/controls.tres"); profile.controls = load(folder + "/controls.tres")
	var save := PSXSaveProfile.new(); save.game_id = "action3d_" + folder.sha256_text().left(12); save.currency_id = &"shards"; save.currency_title = "Shards"; save.menu_title = "EXPLORER LOG"
	error |= ResourceSaver.save(save, folder + "/save_profile.tres"); profile.save_profile = load(folder + "/save_profile.tres")
	var transition := PSXTransition.new(); transition.duration = 0.4
	error |= ResourceSaver.save(transition, folder + "/transition.tres"); profile.transition = load(folder + "/transition.tres")
	var layout := PSXInventoryLayout.create(PSXInventoryLayout.Preset.GRID); layout.title = "EXPLORER PACK"; layout.sections[0].slot_count = 24; layout.sections[2].equipment_slots.assign([&"weapon", &"item"]); layout.sections[3].counter_item = &"shards"; layout.sections[3].title = "SHARDS"
	error |= ResourceSaver.save(layout, folder + "/inventory_layout.tres"); profile.inventory_layout = load(folder + "/inventory_layout.tres")
	profile.entry_scene = folder + "/plaza.tscn"
	error |= ResourceSaver.save(profile, folder + "/action_profile.tres"); profile = load(folder + "/action_profile.tres")
	error |= SAVE._save(_model(false), folder + "/explorer.tscn"); error |= SAVE._save(_model(true), folder + "/sentry.tscn")
	error |= SAVE._save(_player(profile, folder), folder + "/player.tscn")
	for ruins in [false, true]: error |= SAVE._save(_room(profile, folder, items, ruins), folder + ("/ruins.tscn" if ruins else "/plaza.tscn"))
	return {"error": error, "entry": profile.entry_scene, "profile": folder + "/action_profile.tres"}
static func _model(enemy: bool) -> Node3D:
	var definition := PSXRPGCharacter.new(); definition.color = Color("c39a62") if enemy else Color("458eb1")
	var model := ART.character(definition)
	ART.box(model, "Helmet", Vector3(0, 1.7, 0), Vector3(0.65, 0.28, 0.6), definition.color)
	ART.box(model, "ArmCannon", Vector3(-0.45, 0.95, 0.3), Vector3(0.34, 0.34, 0.8), definition.color.darkened(0.25))
	ART.box(model, "Emitter", Vector3(-0.45, 0.95, 0.72), Vector3(0.24, 0.24, 0.05), Color("b5f1ed") if not enemy else Color("ffe0a1"))
	return model
static func _player(profile: PSXAction3DProfile, folder: String) -> PSXAction3DPlayer:
	var player := PSXAction3DPlayer.new(); player.name = "Player"; player.profile = profile; player.set_meta("psx_id", "hero"); player.collision_layer = 2; player.collision_mask = 1 | 4; player.floor_snap_length = 0.2; player.safe_margin = 0.02
	BOX._shape(player, Vector3(0.6, 1.7, 0.6), Vector3.UP * 0.85)
	player.health = PSXAdventureHealth.new(); player.inventory = PSXHorrorInventory.new(); player.inventory.profile = profile; player.inventory.layout = profile.inventory_layout; player.inventory.starting_items = profile.starting_items; player.inventory.starting_quantities = profile.starting_quantities; player.inventory.starter_grant_key = StringName("action3d:starter:" + profile.save_profile.game_id)
	player.equipment = PSXAdventureEquipment.new(); player.input_source = PSXSideInput.new(); player.input_source.profile = profile.controls; player.combat = PSXAction3DCombat.new()
	for row in [["Health", player.health], ["Inventory", player.inventory], ["Equipment", player.equipment], ["InputSource", player.input_source], ["Combat", player.combat]]: row[1].name = row[0]; player.add_child(row[1])
	player.visual = load(folder + "/explorer.tscn").instantiate(); player.visual.name = "Visual"; player.add_child(player.visual)
	return player
static func _room(profile: PSXAction3DProfile, folder: String, items: Dictionary, ruins: bool) -> Node3D:
	var room := Node3D.new(); room.name = "SignalRuins" if ruins else "BeaconPlaza"; room.set_script(load(BASE + "room.gd")); room.horror_profile = profile; room.title = "SIGNAL RUINS" if ruins else "BEACON PLAZA"
	var env := WorldEnvironment.new(); var environment := Environment.new(); environment.background_mode = Environment.BG_COLOR; environment.background_color = Color("24374b") if ruins else Color("799fae"); environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; environment.ambient_light_color = Color("c3d0c8"); environment.ambient_light_energy = 0.7; env.environment = environment; room.add_child(env)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-60, -20, 0); light.light_energy = 1.1; room.add_child(light)
	BOX._box(room, "Ground", Vector3(0, -0.5, 0), Vector3(26, 1, 28), Color("4e6e65") if ruins else Color("899875"))
	for x in [-13, 13]: BOX._box(room, "Boundary", Vector3(x, 1.5, 0), Vector3(0.5, 3, 28), Color("727b6e"))
	for z in [-14, 14]: BOX._box(room, "Boundary", Vector3(0, 1.5, z), Vector3(26, 3, 0.5), Color("727b6e"))
	for z in range(-12, 13, 3): ART.box(room, "Path", Vector3(0, 0.006, z), Vector3(4, 0.012, 2.85), Color("a0a48b"))
	for at in [Vector3(5, 0, 1), Vector3(-5, 0, -5), Vector3(7, 0, -8)]:
		BOX._box(room, "Cover", at + Vector3.UP * 0.9, Vector3(1.8, 1.8, 1.8), Color("708a83"))
		ART.box(room, "Cap", at + Vector3.UP * 1.9, Vector3(2.1, 0.2, 2.1), Color("a3b4a0"))
	var cameras := PSXAction3DCamera.new(); cameras.name = "Cameras"; room.add_child(cameras)
	var camera := Camera3D.new(); camera.name = "FollowCamera"; camera.near = 0.08; camera.set_meta("psx_id", "room_camera"); room.add_child(camera); cameras.shoulder = camera; cameras.fallback = camera
	var player: Node3D = load(folder + "/player.tscn").instantiate(); player.position = Vector3(0, 0.1, 8); room.add_child(player)
	var entry := Marker3D.new(); entry.name = "Entry"; entry.position = player.position; entry.set_meta("psx_id", "entry"); room.add_child(entry)
	var save := HORROR._marker(room, "SaveTerminal", "Save explorer log", Vector3(3, 0, 10), 3, Color("90c5b9")); save.chapter = "Chapter 1: The sleeping beacon"
	HORROR._marker(room, "Storage", "Item storage", Vector3(6, 0, 10), 4, Color("bfac80"))
	var door := HORROR._marker(room, "Exit", "Return to plaza" if ruins else "Enter signal ruins", Vector3(0, 0, -11), 2, Color("75a8bc")); door.destination = folder + ("/plaza.tscn" if ruins else "/ruins.tscn")
	if not ruins:
		for index in 3:
			var at := Vector3(-7, (index + 1) * 0.4, 5 - index * 2.3)
			BOX._box(room, "JumpPlatform%d" % index, at, Vector3(2.4, (index + 1) * 0.8, 1.8), Color("b09f79"))
		var cell := HORROR._marker(room, "RelayCell", "Take relay cell", Vector3(-7, 2.4, 0.4), 0, Color("a1d9c9")); cell.item = items.relay_cell; cell.completion_flag = &"action3d:cell_taken"
		var relay := HORROR._marker(room, "Relay", "Power beacon relay", Vector3(3, 0, -9), 1, Color("7cbac2")); relay.required_item = &"relay_cell"; relay.text = "Find the relay cell atop the west platforms."; relay.completion_flag = &"action3d:ruins_open"
		door.required_flags.assign([&"action3d:ruins_open"]); door.text = "The beacon relay must be powered."
		var finish := HORROR._marker(room, "CoreTerminal", "Restore beacon", Vector3(-3, 0, -9), 1, Color("d3bb79")); finish.required_item = &"ruin_core"; finish.consume_item = false; finish.text = "Recover the ancient core from the ruin guardian."; finish.completion_flag = &"action3d:complete"
		var shop := preload(BASE + "upgrade.gd").new(); shop.name = "Upgrade"; shop.caption = "Upgrade buster / 20 shards"; shop.position = Vector3(-4, 0, 8); shop.kind = PSXHorrorInteraction.Kind.PICKUP; shop.item = items.buster_mk2; shop.completion_flag = &"action3d:upgrade"; room.add_child(shop); ART.box(shop, "Workbench", Vector3.UP * 0.7, Vector3(1.8, 1.4, 1), Color("7196aa"))
		for index in 3:
			var pickup := HORROR._marker(room, "Shards%d" % index, "Collect energy shards", Vector3(7 - index * 7, 0, 5 - index * 4), 0, Color("6fd2d8")); pickup.item = items.shards; pickup.quantity = 10; pickup.completion_flag = StringName("action3d:shards%d" % index)
		_enemy(room, folder, "Scout", Vector3(4, 0, -5), 48, &"action3d:scout", false)
	else:
		_enemy(room, folder, "Sentry", Vector3(-7, 0, -2), 60, &"action3d:sentry", true)
		var boss := _enemy(room, folder, "Guardian", Vector3(0, 0, -7), 180, &"action3d:guardian", true); boss.attack_interval = 0.85; boss.damage = 20; boss.projectile_speed = 8
		var core := HORROR._marker(room, "AncientCore", "Recover ancient core", Vector3(0, 0, -10), 0, Color("ebd490")); core.item = items.ruin_core; core.required_flags.assign([&"action3d:guardian"]); core.text = "Defeat the guardian to recover the core."; core.completion_flag = &"action3d:core_taken"
	for child in room.get_children():
		if child is PSXHorrorInteraction: child.show_world_label = false
	return room
static func _enemy(room: Node3D, folder: String, name: String, at: Vector3, hp: int, flag: StringName, ranged: bool) -> PSXHorrorEnemy:
	var enemy := preload(BASE + "enemy.gd").new(); enemy.name = name; enemy.position = at; enemy.maximum_health = hp; enemy.defeated_flag = flag; enemy.collision_layer = 4; enemy.collision_mask = 1 | 2 | 4; enemy.detection_radius = 14; enemy.ranged = ranged; enemy.speed = 1.7; enemy.attack_interval = 1.5
	BOX._shape(enemy, Vector3(0.8, 1.8, 0.8), Vector3.UP * 0.9); enemy.add_child(load(folder + "/sentry.tscn").instantiate()); room.add_child(enemy)
	return enemy
