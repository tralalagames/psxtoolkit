@tool
extends RefCounted
const BASE := "res://addons/psx_toolkit/primers/turn_based_rpg/"
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
const RAIL = preload("res://addons/psx_toolkit/editor/rail_builder.gd")
static func generate(folder: String, use_3d := false, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and FileAccess.file_exists(folder + "/rpg_profile.tres") and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var skills := {}
	for row in [["attack", "Attack", 0, 0, 3, 0, false, 1], ["guard", "Guard", 4, 4, 0, 0, false, 1], ["ember", "Ember", 0, 0, 9, 4, true, 1], ["mend", "Mend", 1, 2, 22, 3, true, 1], ["gust", "Gust", 0, 1, 5, 6, true, 2], ["frost", "Frost", 0, 0, 8, 3, true, 1], ["rally", "Rally", 3, 5, 18, 6, true, 3], ["power_strike", "Power Strike", 0, 0, 12, 2, false, 2], ["starfall", "Starfall", 0, 1, 6, 4, true, 1]]:
		var skill := PSXRPGSkill.new()
		skill.id = StringName(row[0]); skill.title = row[1]; skill.effect = row[2]; skill.target = row[3]
		skill.power = row[4]; skill.mp_cost = row[5]; skill.magic = row[6]; skill.learn_level = row[7]
		skill.melee_motion = not skill.magic
		skill.element = &"fire" if skill.id == &"ember" else (&"ice" if skill.id == &"frost" else &"physical")
		skill.tint = Color("ffb278") if skill.id == &"ember" else (Color("9bdef0") if skill.effect == 0 else Color("a0e8b5"))
		error |= ResourceSaver.save(skill, folder + "/skill_" + row[0] + ".tres")
		skills[row[0]] = load(folder + "/skill_" + row[0] + ".tres")
	var items := {}
	for row in [["rpg_gold", "Gold", "coin", 2, 0], ["tonic", "Tonic", "herb", 1, 0], ["ether", "Ether", "spark", 1, 0], ["revival_seed", "Revival Seed", "key", 1, 0], ["copper_sabre", "Copper Sabre", "sword", 3, 1], ["willow_staff", "Willow Staff", "spark", 3, 1], ["ranger_bow", "Ranger Bow", "bow", 3, 1], ["woven_cloak", "Woven Cloak", "armor", 3, 2], ["sunblade", "Sunblade", "sword", 3, 1], ["star_seal", "Starwell Seal", "key", 0, 0]]:
		var item := PSXItem.new()
		item.id = StringName(row[0]); item.display_name = row[1]; item.category = row[3]; item.equipment_kind = row[4]
		item.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/" + row[2] + ".svg")
		if item.category == PSXItem.Category.CONSUMABLE:
			var action := PSXRPGSkill.new()
			action.id = item.id; action.item_id = item.id; action.title = item.display_name
			action.effect = PSXRPGSkill.Effect.HEAL if item.id == &"tonic" else (PSXRPGSkill.Effect.RESTORE_MP if item.id == &"ether" else PSXRPGSkill.Effect.REVIVE)
			action.target = PSXRPGSkill.Target.FALLEN_ALLY if item.id == &"revival_seed" else PSXRPGSkill.Target.ALLY
			action.power = 28 if item.id == &"tonic" else 14
			action.melee_motion = false
			action.tint = Color("a0e8b5")
			item.behavior = action
			item.description = "Restore 28 HP to a living ally." if item.id == &"tonic" else ("Restore 14 MP to a living ally." if item.id == &"ether" else "Revive a fallen ally with 14 HP.")
		elif item.category == PSXItem.Category.EQUIPMENT:
			var gear := PSXRPGGear.new()
			if item.id == &"woven_cloak": gear.defense = 2
			elif item.id == &"willow_staff": gear.magic = 3
			elif item.id == &"ranger_bow": gear.attack = 2; gear.speed = 1
			else: gear.attack = 6 if item.id == &"sunblade" else 3
			item.behavior = gear
			item.description = "ATK +%d / DEF +%d\nMAG +%d / SPD +%d\nU/O: choose party member." % [gear.attack, gear.defense, gear.magic, gear.speed]
		else: item.description = "The restored Starwell's ancient seal." if item.id == &"star_seal" else "Shared party currency."
		error |= ResourceSaver.save(item, folder + "/" + row[0] + ".tres")
		items[row[0]] = load(folder + "/" + row[0] + ".tres")
	var characters := {}
	for row in [["arin", "Arin", "Vanguard", 40, 6, 9, 5, 4, 7, "79bca6"], ["mira", "Mira", "Arcanist", 28, 22, 4, 2, 11, 8, "aa94cb"], ["tavi", "Tavi", "Ranger", 34, 12, 8, 3, 7, 10, "d6b075"], ["bramble", "Bramble", "", 25, 0, 6, 2, 3, 5, "91ab73"], ["kite", "Dusk Kite", "", 21, 4, 7, 1, 5, 9, "c8958c"], ["guardian", "Starwell Warden", "", 125, 20, 12, 5, 10, 6, "849cc2"]]:
		var character := PSXRPGCharacter.new()
		character.id = StringName(row[0]); character.title = row[1]; character.role = row[2]
		character.health = row[3]; character.mana = row[4]; character.attack = row[5]; character.defense = row[6]
		character.magic = row[7]; character.speed = row[8]; character.color = Color(row[9])
		character.monster = row[2] == ""
		match character.id:
			&"arin": character.weapon_id = &"copper_sabre"; character.skills.assign([skills.power_strike])
			&"mira": character.weapon_id = &"willow_staff"; character.skills.assign([skills.ember, skills.mend, skills.gust, skills.rally])
			&"tavi": character.weapon_id = &"ranger_bow"; character.skills.assign([skills.frost, skills.mend])
			&"bramble": character.weakness = &"fire"
			&"kite": character.skills.assign([skills.frost])
			&"guardian": character.skills.assign([skills.starfall]); character.weakness = &"ice"
		if not character.monster: character.armor_id = &"woven_cloak"
		if use_3d:
			error |= SAVE._save(ART.character(character), folder + "/model_" + row[0] + ".tscn")
			character.model = load(folder + "/model_" + row[0] + ".tscn")
		error |= ResourceSaver.save(character, folder + "/character_" + row[0] + ".tres")
		characters[row[0]] = load(folder + "/character_" + row[0] + ".tres")
	if use_3d: error |= SAVE._save(_arena(), folder + "/battle_arena.tscn")
	var layouts: Array[PSXRPGBattleLayout] = []
	for index in (4 if use_3d else 3):
		var layout := PSXRPGBattleLayout.new()
		layout.title = ["Side formation", "Enemy front", "Visible party", "Mobile arena"][index]
		layout.formation = index if index < 3 else 0
		layout.use_3d = use_3d
		layout.mobile_arena = index == 3
		layout.camera_position = Vector3(0, 4, 10) if index == 1 else (Vector3(0, 6, 12) if index == 2 else Vector3(5, 6, 12))
		layout.camera_focus = Vector3(0, 0.8, -1) if index == 1 else Vector3(0, 0.8, 0)
		layout.camera_closeup = 0.65 if index == 3 else 0.4
		if use_3d: layout.arena_scene = load(folder + "/battle_arena.tscn")
		error |= ResourceSaver.save(layout, folder + "/layout_%d.tres" % index)
		layouts.append(load(folder + "/layout_%d.tres" % index))
	var transition := PSXTransition.new()
	transition.style = PSXTransition.Style.SHATTER
	transition.duration = 0.65
	error |= ResourceSaver.save(transition, folder + "/battle_transition.tres")
	error |= ResourceSaver.save(PSXRPGRules.new(), folder + "/rules.tres")
	error |= ResourceSaver.save(PSXRPGEnemyAI.new(), folder + "/enemy_ai.tres")
	var save := PSXSaveProfile.new()
	save.game_id = "rpg_" + folder.sha256_text().left(12)
	save.currency_id = &"rpg_gold"; save.currency_title = "Gold"; save.menu_title = "STARWELL MEMORIES"
	error |= ResourceSaver.save(save, folder + "/save_profile.tres")
	error |= ResourceSaver.save(PSXSideControls.create(), folder + "/controls.tres")
	var inventory_layout := PSXInventoryLayout.create()
	inventory_layout.title = "PARTY INVENTORY"
	inventory_layout.sections[1].title = "CONSUMABLES"
	inventory_layout.sections[1].filter = PSXInventorySection.Filter.CONSUMABLES
	inventory_layout.sections[2].title = "KEY ITEMS"
	inventory_layout.sections[2].filter = PSXInventorySection.Filter.KEY_ITEMS
	inventory_layout.sections[4].counter_item = &"rpg_gold"
	inventory_layout.sections[4].title = "GOLD"
	inventory_layout.sections[5].equipment_slots.assign([&"weapon", &"armor", &"item"])
	error |= ResourceSaver.save(inventory_layout, folder + "/inventory_layout.tres")
	var profile := PSXRPGProfile.new()
	profile.party.assign([characters.arin, characters.mira, characters.tavi])
	profile.rules = load(folder + "/rules.tres")
	profile.attack = skills.attack; profile.guard = skills.guard; profile.layout = layouts[0]
	profile.transition = load(folder + "/battle_transition.tres")
	profile.save_profile = load(folder + "/save_profile.tres")
	profile.controls = load(folder + "/controls.tres")
	profile.inventory_layout = load(folder + "/inventory_layout.tres")
	profile.currency = items.rpg_gold
	for row in [["rpg_gold", 25], ["tonic", 5], ["ether", 3], ["revival_seed", 2], ["copper_sabre", 1], ["willow_staff", 1], ["ranger_bow", 1], ["woven_cloak", 3]]:
		profile.items.append(items[row[0]]); profile.quantities.append(row[1])
	profile.entry_scene = folder + "/hamlet.tscn"
	error |= ResourceSaver.save(profile, folder + "/rpg_profile.tres")
	profile = load(folder + "/rpg_profile.tres")
	var encounters: Array[PSXRPGEncounter] = []
	for index in layouts.size():
		var encounter := PSXRPGEncounter.new()
		encounter.id = StringName("trial_%d" % index); encounter.title = "Starwell trail"
		encounter.enemies.assign([characters.bramble, characters.kite])
		encounter.experience = 20; encounter.money = 12
		encounter.loot.assign([items.tonic])
		encounter.victory_flags.assign([&"rpg_trial_clear"])
		encounter.layout = layouts[index]
		encounter.enemy_ai = load(folder + "/enemy_ai.tres")
		error |= ResourceSaver.save(encounter, folder + "/encounter_%d.tres" % index)
		encounters.append(load(folder + "/encounter_%d.tres" % index))
	var boss := PSXRPGEncounter.new()
	boss.id = &"starwell_warden"; boss.title = "The Starwell Warden"; boss.enemies.assign([characters.guardian])
	boss.experience = 38; boss.money = 60; boss.can_escape = false
	boss.loot.assign([items.star_seal, items.sunblade]); boss.required_flags.assign([&"rpg_trial_clear"]); boss.victory_flags.assign([&"rpg_story_complete"])
	boss.layout = layouts.back(); boss.enemy_ai = load(folder + "/enemy_ai.tres")
	error |= ResourceSaver.save(boss, folder + "/boss.tres")
	error |= SAVE._save(_player(profile, use_3d), folder + "/player.tscn")
	for ruins in [false, true]:
		var path := folder + ("/sanctum.tscn" if ruins else "/hamlet.tscn")
		var room := _field_3d(folder, profile, encounters, load(folder + "/boss.tres"), ruins) if use_3d else _field_2d(folder, profile, encounters, load(folder + "/boss.tres"), ruins)
		error |= SAVE._save(room, path)
	return {"error": error, "entry": profile.entry_scene, "profile": folder + "/rpg_profile.tres"}
static func _player(profile: PSXRPGProfile, use_3d: bool) -> Node:
	var player: Node = PSXRPGPlayer3D.new() if use_3d else PSXRPGPlayer2D.new()
	player.name = "Player"; player.profile = profile; player.set_meta("psx_id", "hero")
	player.collision_layer = 2; player.collision_mask = 1
	player.party = PSXRPGParty.new(); player.party.profile = profile
	player.health = PSXAdventureHealth.new()
	player.inventory = PSXRPGInventory.new()
	player.inventory.starter_grant_key = StringName("rpg:starter:" + profile.save_profile.game_id)
	player.inventory.layout = profile.inventory_layout
	player.inventory.starting_items = profile.items; player.inventory.starting_quantities = profile.quantities
	player.equipment = PSXAdventureEquipment.new(); player.input_source = PSXSideInput.new(); player.input_source.profile = profile.controls
	player.explorer = PSXRPGExplorer.new()
	for row in [["Party", player.party], ["Health", player.health], ["Inventory", player.inventory], ["Equipment", player.equipment], ["InputSource", player.input_source], ["Explorer", player.explorer]]:
		row[1].name = row[0]; player.add_child(row[1])
	if use_3d:
		player.safe_margin = 0.02; player.floor_snap_length = 0.2
		RAIL._shape(player, Vector3(0.6, 1.7, 0.6), Vector3.UP * 0.85)
		player.visual = ART.character(profile.party[0]); player.add_child(player.visual)
	else:
		var shape := CollisionShape2D.new(); var box := RectangleShape2D.new(); box.size = Vector2(11, 8); shape.shape = box; shape.position.y = -4; player.add_child(shape)
		var visual := Node2D.new(); visual.name = "Visual"; visual.set_script(load(BASE + "actor_2d.gd")); visual.definition = profile.party[0]; visual.scale = Vector2.ONE * 0.75; player.add_child(visual)
	return player
static func _room(profile: PSXRPGProfile, use_3d: bool, ruins: bool) -> Node:
	var room: Node = Node3D.new() if use_3d else Node2D.new()
	room.set_script(load(BASE + "field_room.gd"))
	room.name = "StarwellSanctum" if ruins else "StarwellHamlet"
	room.rpg_profile = profile; room.title = "STARWELL SANCTUM" if ruins else "STARWELL HAMLET"
	return room
static func _field_2d(folder: String, profile: PSXRPGProfile, encounters: Array[PSXRPGEncounter], boss: PSXRPGEncounter, ruins: bool) -> Node:
	var room := _room(profile, false, ruins)
	var art := Node2D.new(); art.name = "GroundArt"; art.set_script(load(BASE + "field_art_2d.gd")); art.ruins = ruins; room.add_child(art)
	for rect in [Rect2(0, 20, 426, 10), Rect2(0, 205, 426, 10), Rect2(0, 20, 12, 195), Rect2(414, 20, 12, 195)]: _wall_2d(room, rect)
	for at in [Vector2(40, 116), Vector2(150, 115), Vector2(280, 115), Vector2(390, 116)]:
		_wall_2d(room, Rect2(at - Vector2(8, 10), Vector2(16, 20)))
		var tree := Polygon2D.new(); tree.position = at; tree.polygon = PackedVector2Array([Vector2(-13, -6), Vector2(-10, -25), Vector2(0, -34), Vector2(12, -23), Vector2(15, -6)]); tree.color = Color("3c5c53") if not ruins else Color("a4a18b"); room.add_child(tree)
	var player := (load(folder + "/player.tscn") as PackedScene).instantiate(); player.position = Vector2(210, 175); room.add_child(player)
	var spawn := Marker2D.new(); spawn.name = "Entry"; spawn.position = player.position; spawn.set_meta("psx_id", "entry"); room.add_child(spawn)
	if ruins: _marker_2d(room, Vector2(212, 96), "Warden", 0, boss)
	else:
		for index in encounters.size(): _marker_2d(room, Vector2(80 + index * 130, 86), encounters[index].layout.title, 0, encounters[index])
	_marker_2d(room, Vector2(42, 166), "Save crystal", 1)
	_marker_2d(room, Vector2(112, 166), "Rest", 2)
	var door := _marker_2d(room, Vector2(381, 166), "Hamlet" if ruins else "Sanctum", 3)
	door.destination = folder + ("/hamlet.tscn" if ruins else "/sanctum.tscn")
	return room
static func _wall_2d(parent: Node, rect: Rect2) -> void:
	var wall := StaticBody2D.new(); wall.position = rect.get_center()
	var collision := CollisionShape2D.new(); var shape := RectangleShape2D.new(); shape.size = rect.size; collision.shape = shape; wall.add_child(collision); parent.add_child(wall)
static func _marker_2d(parent: Node, at: Vector2, caption: String, kind: int, encounter: PSXRPGEncounter = null) -> Node:
	var marker := Node2D.new(); marker.set_script(load(BASE + "marker.gd")); marker.name = caption.replace(" ", ""); marker.position = at; marker.caption = caption; marker.kind = kind; marker.encounter = encounter; parent.add_child(marker, true)
	if encounter != null:
		var art := Node2D.new(); art.set_script(load(BASE + "actor_2d.gd")); art.definition = encounter.enemies[0]; art.scale = Vector2.ONE * 0.6; marker.add_child(art)
	else:
		var gem := Polygon2D.new(); gem.polygon = PackedVector2Array([Vector2(0, -19), Vector2(7, -10), Vector2(0, -1), Vector2(-7, -10)]); gem.color = Color("8dd7d3") if kind == 1 else Color("ddba7e"); marker.add_child(gem)
	var label := Label.new(); label.text = caption; label.position = Vector2(-48, 3); label.size.x = 96; label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.add_theme_font_size_override("font_size", 8); marker.add_child(label)
	return marker
static func _field_3d(folder: String, profile: PSXRPGProfile, encounters: Array[PSXRPGEncounter], boss: PSXRPGEncounter, ruins: bool) -> Node:
	var room := _room(profile, true, ruins)
	_lighting(room)
	RAIL._box(room, "Floor", Vector3(0, -0.5, 0), Vector3(28, 1, 20), Color("687f70") if not ruins else Color("7b818a"))
	for x in [-14, 14]: RAIL._box(room, "Boundary", Vector3(x, 0.5, 0), Vector3(0.5, 1, 20), Color("a4a18b"))
	for z in [-10, 10]: RAIL._box(room, "Boundary", Vector3(0, 0.5, z), Vector3(28, 1, 0.5), Color("a4a18b"))
	for at in [Vector3(-10, 0, 0), Vector3(-3, 0, 1), Vector3(5, 0, 1), Vector3(12, 0, -5)]:
		RAIL._box(room, "Column", at + Vector3.UP * 1.4, Vector3(0.9, 2.8, 0.9), Color("a4a18b"))
		ART.box(room, "Capital", at + Vector3.UP * 2.9, Vector3(1.3, 0.3, 1.3), Color("c1b894"))
	var player := (load(folder + "/player.tscn") as PackedScene).instantiate(); player.position = Vector3(0, 0.05, 5); room.add_child(player)
	var spawn := Marker3D.new(); spawn.name = "Entry"; spawn.position = player.position; spawn.set_meta("psx_id", "entry"); room.add_child(spawn)
	if ruins: _marker_3d(room, Vector3(0, 0, -4), "Warden", 0, boss)
	else:
		for index in encounters.size(): _marker_3d(room, Vector3(-9 + index * 6, 0, -4), encounters[index].layout.title, 0, encounters[index])
	_marker_3d(room, Vector3(-10, 0, 6), "Save crystal", 1)
	_marker_3d(room, Vector3(-5, 0, 6), "Rest", 2)
	var door := _marker_3d(room, Vector3(10, 0, 6), "Hamlet" if ruins else "Sanctum", 3)
	door.destination = folder + ("/hamlet.tscn" if ruins else "/sanctum.tscn")
	var guide := Path3D.new(); guide.name = "CameraGuide"; guide.curve = RAIL._curve([Vector3(-11, 0, 1), Vector3(-4, 0, -1), Vector3(4, 0, 0), Vector3(11, 0, 2)]); room.add_child(guide)
	var path := Path3D.new(); path.name = "CameraPath"; path.curve = RAIL._curve([Vector3(-6, 14, 18), Vector3(-2, 13, 17), Vector3(4, 14, 16), Vector3(9, 14, 15 if not ruins else 10)]); room.add_child(path)
	var camera := PSXRPGFieldCamera.new(); camera.name = "CameraRig"; camera.target = player; camera.guide = guide; camera.camera_path = path; camera.fov = 55; camera.set_meta("psx_id", "room_camera"); room.add_child(camera)
	return room
static func _marker_3d(parent: Node3D, at: Vector3, caption: String, kind: int, encounter: PSXRPGEncounter = null) -> Node:
	var marker := Node3D.new(); marker.set_script(load(BASE + "marker.gd")); marker.name = caption.replace(" ", ""); marker.position = at; marker.caption = caption; marker.kind = kind; marker.encounter = encounter; parent.add_child(marker, true)
	if encounter != null: marker.add_child(ART.character(encounter.enemies[0]))
	else:
		ART.box(marker, "Pedestal", Vector3.UP * 0.15, Vector3(1, 0.3, 1), Color("a4a18b"))
		var gem := ART.box(marker, "Crystal", Vector3.UP * 0.9, Vector3(0.5, 0.8, 0.5), Color("8dd7d3") if kind == 1 else Color("ddba7e")); gem.rotation.z = 0.35
	var label := Label3D.new(); label.text = caption; label.position.y = 2; label.font_size = 32; label.pixel_size = 0.025; label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; marker.add_child(label)
	return marker
static func _lighting(room: Node) -> void:
	var environment := WorldEnvironment.new(); environment.name = "Environment"; environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR; environment.environment.background_color = Color("526b7d")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; environment.environment.ambient_light_color = Color("c8d6d8"); environment.environment.ambient_light_energy = 0.4; room.add_child(environment)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.rotation_degrees = Vector3(-45, -30, 0); sun.light_energy = 0.7; sun.shadow_enabled = true; room.add_child(sun)
static func _arena() -> Node3D:
	var room := Node3D.new(); room.name = "StarwellArena"
	_lighting(room)
	ART.box(room, "Stage", Vector3(0, -0.5, 0), Vector3(16, 1, 13), Color("809080"))
	for x in [-7, -4, 4, 7]:
		ART.box(room, "Pillar", Vector3(x, 1.4, -5), Vector3(0.9, 2.8, 0.9), Color("adb197"))
		ART.box(room, "Capital", Vector3(x, 3, -5), Vector3(1.4, 0.4, 1.4), Color("c4bb99"))
	return room

