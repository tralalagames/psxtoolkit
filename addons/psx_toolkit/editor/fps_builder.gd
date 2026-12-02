@tool
extends RefCounted
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
const HORROR = preload("res://addons/psx_toolkit/editor/horror_builder.gd")
const ACTION = preload("res://addons/psx_toolkit/editor/action_3d_builder.gd")
const BOX = preload("res://addons/psx_toolkit/editor/rail_builder.gd")
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
static func generate(folder: String, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var items := {}
	for row in [["pistol", "Service pistol", 3, 1, "bow"], ["rifle", "Pulse rifle", 3, 1, "bow"], ["rounds", "Rounds", 0, 0, "spark"], ["medkit", "Medkit", 1, 0, "herb"], ["armor", "Security vest", 3, 2, "armor"], ["red_key", "Red access card", 0, 0, "key"], ["relay_core", "Relay core", 0, 0, "spark"]]:
		var item := PSXItem.new(); item.id = row[0]; item.display_name = row[1]; item.category = row[2]; item.equipment_kind = row[3]; item.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/" + row[4] + ".svg")
		if item.equipment_kind == PSXItem.EquipmentKind.WEAPON:
			var gun := PSXFPSWeapon.new(); gun.ammunition = &"rounds"; gun.automatic = item.id == &"rifle"; gun.damage = 16 if gun.automatic else 25; gun.fire_interval = 0.12 if gun.automatic else 0.28; gun.magazine_size = 24 if gun.automatic else 8; gun.reload_seconds = 1.5 if gun.automatic else 1.0
			item.behavior = gun; item.description = "Reload from shared rounds. Equip in the inventory or cycle owned weapons."
		elif item.id == &"medkit":
			var heal := PSXAdventureHealAction.new(); heal.item_id = item.id; heal.healing = 35; item.behavior = heal; item.description = "Restores 35 health."
		elif item.id == &"armor":
			var armor := PSXAdventureArmor.new(); armor.defense = 4; item.behavior = armor; item.description = "Reduces each incoming hit by 4."
		else: item.description = {"rounds": "Reserve ammunition for both weapons.", "red_key": "Opens the reactor access door.", "relay_core": "Return this core to the outpost uplink."}[str(item.id)]
		error |= ResourceSaver.save(item, folder + "/" + row[0] + ".tres"); items[row[0]] = load(folder + "/" + row[0] + ".tres")
	var profile := PSXFPSProfile.new(); profile.walk_speed = 4.8; profile.run_multiplier = 1.5; profile.jump_speed = 6.0; profile.pitch_limit_degrees = 85; profile.combat_view = 1; profile.allow_view_switch = false; profile.inventory_capacity = 16; profile.stack_limits = {"rounds": 240, "medkit": 9}; profile.starting_items.assign([items.pistol, items.rounds, items.medkit]); profile.starting_quantities.assign([1, 64, 2]); profile.entry_scene = folder + "/outpost.tscn"
	if ResourceLoader.exists("res://examples/timeline/workshop.tscn"): profile.menu_scene = "res://examples/timeline/workshop.tscn"; profile.menu_caption = "Return to workshop"
	var controls: PSXSideControls = preload("res://addons/psx_toolkit/primers/survival_horror/controls.gd").create()
	for binding in controls.bindings:
		if binding.action == &"sh_interact": binding.button = JOY_BUTTON_Y
		if binding.action == &"sh_view": binding.button = JOY_BUTTON_INVALID; binding.title = "Recenter pitch"
	for row in [["sh_jump", "Jump", KEY_SPACE, JOY_BUTTON_A], ["sh_pause", "Pause", KEY_ESCAPE, JOY_BUTTON_START], ["fps_reload", "Reload", KEY_R, JOY_BUTTON_X], ["fps_previous", "Previous weapon", KEY_U, JOY_BUTTON_LEFT_SHOULDER], ["fps_next", "Next weapon", KEY_O, JOY_BUTTON_RIGHT_SHOULDER]]:
		var binding := PSXAdventureBinding.new(); binding.action = row[0]; binding.title = row[1]; binding.key = row[2]; binding.button = row[3]; controls.bindings.append(binding)
	error |= ResourceSaver.save(controls, folder + "/controls.tres"); profile.controls = load(folder + "/controls.tres")
	var save := PSXSaveProfile.new(); save.game_id = "fps_" + folder.sha256_text().left(12); save.currency_id = &"rounds"; save.currency_title = "Reserve rounds"; save.menu_title = "FIELD TERMINAL"
	error |= ResourceSaver.save(save, folder + "/save_profile.tres"); profile.save_profile = load(folder + "/save_profile.tres")
	var transition := PSXTransition.new(); transition.duration = 0.4
	error |= ResourceSaver.save(transition, folder + "/transition.tres"); profile.transition = load(folder + "/transition.tres")
	var layout := PSXInventoryLayout.create(PSXInventoryLayout.Preset.GRID); layout.title = "FIELD PACK"; layout.sections[0].slot_count = 16; layout.sections[2].equipment_slots.assign([&"weapon", &"armor", &"item"]); layout.sections[3].counter_item = &"rounds"; layout.sections[3].title = "ROUNDS"
	error |= ResourceSaver.save(layout, folder + "/inventory_layout.tres"); profile.inventory_layout = load(folder + "/inventory_layout.tres")
	error |= ResourceSaver.save(profile, folder + "/fps_profile.tres"); profile = load(folder + "/fps_profile.tres")
	error |= SAVE._save(ACTION._model(true), folder + "/sentry.tscn")
	error |= SAVE._save(_player(profile), folder + "/player.tscn")
	for reactor in [false, true]: error |= SAVE._save(_room(profile, folder, items, reactor), folder + ("/reactor.tscn" if reactor else "/outpost.tscn"))
	return {"error": error, "entry": profile.entry_scene, "profile": folder + "/fps_profile.tres"}
static func _player(profile: PSXFPSProfile) -> PSXFPSPlayer:
	var player := PSXFPSPlayer.new(); player.name = "Player"; player.profile = profile; player.set_meta("psx_id", "hero"); player.collision_layer = 2; player.collision_mask = 1 | 4; player.floor_snap_length = 0.2; player.safe_margin = 0.02
	BOX._shape(player, Vector3(0.6, 1.75, 0.6), Vector3.UP * 0.875)
	player.health = PSXAdventureHealth.new(); player.inventory = PSXHorrorInventory.new(); player.inventory.profile = profile; player.inventory.layout = profile.inventory_layout; player.inventory.starting_items = profile.starting_items; player.inventory.starting_quantities = profile.starting_quantities; player.inventory.starter_grant_key = StringName("fps:starter:" + profile.save_profile.game_id)
	player.equipment = PSXAdventureEquipment.new(); player.input_source = PSXSideInput.new(); player.input_source.profile = profile.controls; player.combat = PSXFPSCombat.new()
	for row in [["Health", player.health], ["Inventory", player.inventory], ["Equipment", player.equipment], ["InputSource", player.input_source], ["Combat", player.combat]]: row[1].name = row[0]; player.add_child(row[1])
	player.visual = Node3D.new(); player.visual.name = "Visual"; player.add_child(player.visual)
	return player
static func _room(profile: PSXFPSProfile, folder: String, items: Dictionary, reactor: bool) -> Node3D:
	var room := Node3D.new(); room.name = "Reactor" if reactor else "Outpost"; room.set_script(load("res://addons/psx_toolkit/primers/fps/room.gd")); room.horror_profile = profile; room.title = "REACTOR" if reactor else "RELAY OUTPOST"
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("172d3e"); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("c4dad9"); env.environment.ambient_light_energy = 0.7; room.add_child(env)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-60, -30, 0); light.light_energy = 0.8; room.add_child(light)
	BOX._box(room, "Floor", Vector3(0, -0.5, 0), Vector3(20, 1, 24), Color("364e57"))
	for x in [-10, 10]: BOX._box(room, "Wall", Vector3(x, 2, 0), Vector3(0.4, 4, 24), Color("557880"))
	for z in [-12, 12]: BOX._box(room, "Wall", Vector3(0, 2, z), Vector3(20, 4, 0.4), Color("557880"))
	for z in range(-10, 12, 4):
		ART.box(room, "FloorStripe", Vector3(0, 0.005, z), Vector3(0.2, 0.01, 2), Color("d5b36a"))
		for x in [-9.7, 9.7]: ART.box(room, "LightStrip", Vector3(x, 2.8, z), Vector3(0.1, 0.14, 2), Color("71d7c9"))
	for at in [Vector3(-4, 0.65, 1), Vector3(4, 1, -2), Vector3(-6, 0.35, -5)]: BOX._box(room, "Cover", at, Vector3(2.4, at.y * 2, 2), Color("7a7965"))
	if reactor:
		for x in [-7, 7]:
			BOX._box(room, "ReactorColumn", Vector3(x, 1.5, -7), Vector3(1.8, 3, 1.8), Color("354552"))
			ART.box(room, "EnergyPanel", Vector3(x, 1.6, -6.08), Vector3(1.4, 2.2, 0.04), Color("c78957"))
	var cameras := PSXFPSCamera.new(); cameras.name = "Cameras"; room.add_child(cameras)
	var eye := Camera3D.new(); eye.name = "EyeCamera"; eye.near = 0.05; eye.set_meta("psx_id", "room_camera"); room.add_child(eye); cameras.shoulder = eye; cameras.fallback = eye
	var model := Node3D.new(); model.name = "ViewWeapon"; eye.add_child(model)
	ART.box(model, "Body", Vector3(0.23, -0.23, -0.43), Vector3(0.15, 0.18, 0.36), Color("314453")); ART.box(model, "Barrel", Vector3(0.23, -0.19, -0.64), Vector3(0.07, 0.07, 0.24), Color("b9c4c3")); ART.box(model, "Sight", Vector3(0.23, -0.12, -0.55), Vector3(0.025, 0.025, 0.03), Color("6ef2bb"))
	var player: Node3D = load(folder + "/player.tscn").instantiate(); player.position = Vector3(0, 0.1, 8); room.add_child(player)
	var entry := Marker3D.new(); entry.name = "Entry"; entry.position = player.position; entry.set_meta("psx_id", "entry"); room.add_child(entry)
	var save := HORROR._marker(room, "SaveTerminal", "Save field log", Vector3(2, 0, 8), 3, Color("66cbbb")); save.chapter = "Chapter 1: Dead frequency"
	var ammo := HORROR._marker(room, "Ammo", "Take 32 rounds", Vector3(-2, 0, 6), 0, Color("d8b26b")); ammo.item = items.rounds; ammo.quantity = 32; ammo.completion_flag = StringName("fps:ammo_reactor" if reactor else "fps:ammo_outpost")
	var door := HORROR._marker(room, "Exit", "Return to outpost" if reactor else "Enter reactor", Vector3(0, 0, -10), 2, Color("db7d67")); door.destination = folder + ("/outpost.tscn" if reactor else "/reactor.tscn")
	if reactor:
		var guard := ACTION._enemy(room, folder, "ReactorGuard", Vector3(3, 0, 1), 60, &"fps:reactor_guard", true); guard.detection_radius = 10
		var boss := ACTION._enemy(room, folder, "Guardian", Vector3(0, 0, -6), 220, &"fps:guardian", true); boss.detection_radius = 12; boss.attack_interval = 1.2; boss.damage = 15
		var core := HORROR._marker(room, "Core", "Recover relay core", Vector3(2, 0, -9), 0, Color("a7e5e0")); core.item = items.relay_core; core.required_flags.assign([&"fps:guardian"]); core.text = "Disable the guardian first."; core.completion_flag = &"fps:core_taken"
	else:
		door.required_item = &"red_key"; door.consume_item = false; door.text = "Find the red access card."
		var guard := ACTION._enemy(room, folder, "Guard", Vector3(0, 0, -3), 75, &"fps:guard", true); guard.detection_radius = 8
		var card := HORROR._marker(room, "AccessCard", "Take red access card", Vector3(-5, 0, -8), 0, Color("db7d67")); card.item = items.red_key; card.completion_flag = &"fps:card_taken"
		var rifle := HORROR._marker(room, "Rifle", "Take pulse rifle", Vector3(4, 0, 5), 0, Color("9faeb1")); rifle.item = items.rifle; rifle.completion_flag = &"fps:rifle_taken"
		var armor := HORROR._marker(room, "Armor", "Take security vest", Vector3(-4, 1.3, 1), 0, Color("83ad83")); armor.item = items.armor; armor.completion_flag = &"fps:armor_taken"
		var uplink := HORROR._marker(room, "Uplink", "Restore outpost signal", Vector3(-3, 0, 9), 1, Color("83b8c9")); uplink.required_item = &"relay_core"; uplink.consume_item = false; uplink.completion_flag = &"fps:complete"; uplink.text = "Recover the core from the reactor guardian."; uplink.success_text = "Signal restored / Outpost secure!"
	for child in room.get_children():
		if child is PSXHorrorInteraction: child.show_world_label = false
	return room

