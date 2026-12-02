@tool
extends RefCounted
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
const SOURCES := PSXGameDefinition.EXAMPLE_ROOMS
static func create_game(title: String, genre: String, folder: String, options: Dictionary = {}) -> Dictionary:
	if not PSXGameDefinition.GENRES.has(genre): return {"error": ERR_INVALID_PARAMETER, "message": "Choose a supported game type."}
	if not folder.begins_with("res://") or ".." in folder or folder.trim_prefix("res://").is_empty(): return {"error": ERR_INVALID_PARAMETER, "message": "Choose a new folder inside the project."}
	if DirAccess.dir_exists_absolute(folder) or FileAccess.file_exists(folder): return {"error": ERR_ALREADY_EXISTS, "message": "Choose a new folder; existing work will not be replaced."}
	var content := folder + "/content"
	var result: Dictionary
	match genre:
		"adventure": result = SAVE.generate(content)
		"platformer", "run_and_gun", "metroidvania": result = preload("res://addons/psx_toolkit/editor/side_builder.gd").generate(content, ["platformer", "run_and_gun", "metroidvania"].find(genre))
		"platformer_3d": result = preload("res://addons/psx_toolkit/editor/rail_builder.gd").generate(content)
		"rpg_2d", "rpg_3d": result = preload("res://addons/psx_toolkit/editor/rpg_builder.gd").generate(content, genre == "rpg_3d")
		"survival_horror": result = preload("res://addons/psx_toolkit/editor/horror_builder.gd").generate(content)
		"action_3d": result = preload("res://addons/psx_toolkit/editor/action_3d_builder.gd").generate(content)
		"fps": result = preload("res://addons/psx_toolkit/editor/fps_builder.gd").generate(content)
		"shmup": result = preload("res://addons/psx_toolkit/editor/shmup_builder.gd").generate(content)
		"brawler": result = preload("res://addons/psx_toolkit/editor/brawler_builder.gd").generate(content)
		"dungeon": result = preload("res://addons/psx_toolkit/editor/dungeon_builder.gd").generate(content)
		"tactics": result = preload("res://addons/psx_toolkit/editor/tactics_builder.gd").generate(content)
		"rail_shooter_2d", "rail_shooter_3d": result = preload("res://addons/psx_toolkit/editor/rail_shooter_builder.gd").generate(content,genre == "rail_shooter_3d")
		"vector_shmup": result = preload("res://addons/psx_toolkit/editor/vector_shmup_builder.gd").generate(content)
		"stealth_shooter": result = preload("res://addons/psx_toolkit/editor/stealth_shooter_builder.gd").generate(content)
		"roam_platformer": result = preload("res://addons/psx_toolkit/editor/roam_platformer_builder.gd").generate(content)
		"action_rpg": result = preload("res://addons/psx_toolkit/editor/action_rpg_builder.gd").generate(content)
		"rhythm": result = preload("res://addons/psx_toolkit/editor/rhythm_builder.gd").generate(content)
	if result.error != OK: return result
	var game := PSXGameDefinition.new(); game.title = title.strip_edges(); game.genre = genre; game.folder = folder; game.content_folder = content; game.options = options.duplicate(true)
	game.inventory_enabled = options.get("inventory", genre not in ["platformer", "run_and_gun", "shmup"])
	if game.is_session(): game.inventory_enabled = false
	var probe: Node = load(content + "/player.tscn").instantiate()
	game.player_settings = settings_from(probe, genre)
	probe.free()
	for key in ["stomp", "melee", "shooting"]:
		if options.has(key): game.player_settings.set(key, options[key])
	if game.is_side() or genre == "platformer_3d":
		var settings := game.player_settings
		var weapon_id := ("trail_sword" if game.is_side() else "sky_blade") if settings.melee else ("trail_gun" if game.is_side() else "sky_carbine")
		if settings.melee or settings.shooting:
			var item: PSXItem = load(content + "/" + weapon_id + ".tres")
			var index := -1
			for i in settings.starting_items.size():
				if settings.starting_items[i].equipment_kind == PSXItem.EquipmentKind.WEAPON: index = i; break
			if index < 0: settings.starting_items.append(item); settings.starting_quantities.append(1)
			else: settings.starting_items[index] = item; settings.starting_quantities[index] = 1
	var error := ResourceSaver.save(game.player_settings, folder + "/player_settings.tres")
	game.player_settings = load(folder + "/player_settings.tres")
	if genre in ["survival_horror", "action_rpg", "roam_platformer", "stealth_shooter", "action_3d", "fps", "shmup", "brawler", "dungeon", "tactics"] or game.is_session():
		var path := game.combat_profile_path()
		var profile: Resource = load(path)
		profile.menu_scene = "" # A new game supplies its own title screen.
		if genre == "roam_platformer": profile.capture_enabled = options.get("capture", true)
		if genre == "survival_horror": profile.combat_view = int(options.get("camera", 0))
		if genre == "shmup": profile.vertical = int(options.get("camera", 0)) == 1
		if genre in ["rail_shooter_2d","rail_shooter_3d"]: profile.mode = int(options.get("camera",0))
		error |= ResourceSaver.save(profile, path)
	if game.is_rpg() and genre != "tactics":
		var profile: PSXRPGProfile = load(content + "/rpg_profile.tres")
		var layout: PSXRPGBattleLayout = load(content + "/layout_%d.tres" % int(options.get("formation", 0)))
		profile.layout = layout; error |= ResourceSaver.save(profile, profile.resource_path)
		for file in DirAccess.get_files_at(content):
			if file.begins_with("encounter_") or file == "boss.tres":
				var encounter: PSXRPGEncounter = load(content + "/" + file); encounter.layout = layout; error |= ResourceSaver.save(encounter, encounter.resource_path)
	var base_path: String = content + "/" + SOURCES[genre] + ".tscn"
	var base: Node = load(base_path).instantiate()
	if not options.get("examples", false):
		clean_room(base)
		base.name = "StartRoom"; base.title = game.title
		if base.get("objective") != null: base.objective = "Your first room. Add items, interactions and rooms from PSX Toolkit."
		game.entry_scene = folder + "/start_room.tscn"
		if genre == "rhythm":
			error |= ResourceSaver.save(base.chart,folder+"/start_chart.tres"); base.chart = load(folder+"/start_chart.tres")
	else: game.entry_scene = result.entry
	attach_manager(base, game)
	error |= SAVE._save(base, game.entry_scene if not options.get("examples", false) else base_path)
	# Every authored room uses the same manager, including the stage-map avatar.
	for file in DirAccess.get_files_at(content):
		if file.get_extension() != "tscn" or file == "player.tscn": continue
		var scene: Node = load(content + "/" + file).instantiate()
		if scene.get_node_or_null("Player") != null:
			attach_manager(scene, game); error |= SAVE._save(scene, content + "/" + file)
		else: scene.free()
	if not options.get("examples", false) and (game.is_side() or genre == "platformer_3d"):
		var world: PSXStageWorld = load(content + "/world.tres")
		world.node(StringName(SOURCES[genre])).scene_path = game.entry_scene
		var kept: Array[StringName] = [StringName(SOURCES[genre])]
		if not world.exploration: kept.append(&"camp")
		world.nodes.assign(world.nodes.filter(func(node): return node.id in kept))
		world.routes.assign(world.routes.filter(func(route): return route.from in kept and route.to in kept))
		if not world.map_scene.is_empty() and genre == "platformer_3d":
			var map_room: Node = load(world.map_scene).instantiate()
			for child in map_room.get_children():
				if child is PSXRailMarker and child.kind in [PSXRailMarker.Kind.ENTRANCE, PSXRailMarker.Kind.CAMP] and child.node_id not in kept:
					map_room.remove_child(child); child.free()
			error |= SAVE._save(map_room, world.map_scene)
		error |= ResourceSaver.save(world, world.resource_path)
	if game.is_rpg() or game.is_session() or genre in ["survival_horror", "action_rpg", "roam_platformer", "stealth_shooter", "action_3d", "fps", "shmup", "brawler", "dungeon"]:
		var profile_path := (content + "/rpg_profile.tres") if game.is_rpg() and genre != "tactics" else game.combat_profile_path()
		var profile: Resource = load(profile_path)
		profile.entry_scene = game.entry_scene
		error |= ResourceSaver.save(profile, profile_path)
	error |= ResourceSaver.save(game, folder + "/game.tres")
	return {"error": error, "game": load(folder + "/game.tres") if error == OK else game, "entry": game.entry_scene}
static func settings_from(actor: Node, genre: String) -> PSXPlayerSettings:
	var settings := PSXPlayerSettings.new(); settings.genre = genre
	settings.starting_items.assign(actor.inventory.starting_items); settings.starting_quantities.assign(actor.inventory.starting_quantities)
	settings.maximum_health = actor.health.maximum
	if actor is PSXSessionPlayer:
		settings.maximum_health = actor.profile.maximum_health
		if actor.profile is PSXRailShooterProfile: settings.reticle_speed = actor.profile.aim_speed
		if actor.profile is PSXRhythmProfile: settings.rhythm_offset_ms = actor.profile.input_offset_ms; settings.rhythm_note_speed = actor.profile.note_speed
	elif actor is PSXArcadePlayer:
		settings.walk_speed = actor.profile.walk_speed; settings.run_speed = actor.profile.run_speed; settings.maximum_health = actor.profile.maximum_health; settings.gravity = actor.profile.gravity; settings.jump_height = pow(actor.profile.jump_speed, 2) / (2 * settings.gravity)
	elif actor is PSXAdventurePlayer:
		settings.walk_speed = actor.movement.walk_speed; settings.run_speed = actor.movement.run_speed; settings.gravity = actor.movement.gravity
		settings.jump_height = pow(actor.movement.jump_impulse, 2) / (2 * settings.gravity)
	elif actor is PSXSidePlayer or actor is PSXRailPlayer:
		settings.walk_speed = actor.preset.walk_speed; settings.run_speed = actor.preset.run_speed; settings.gravity = actor.preset.gravity; settings.maximum_health = actor.preset.maximum_health
		settings.jump_height = pow(actor.preset.jump_speed, 2) / (2 * settings.gravity)
		settings.stomp = actor.preset.stomp; settings.melee = actor.preset.melee; settings.shooting = actor.preset.shooting
	elif actor is PSXRPGPlayer2D or actor is PSXRPGPlayer3D:
		settings.party = actor.profile.party
		settings.walk_speed = actor.profile.walk_speed_2d if actor is Node2D else actor.profile.walk_speed_3d; settings.run_speed = settings.walk_speed * actor.profile.run_multiplier
		settings.starting_items.assign(actor.profile.items); settings.starting_quantities.assign(actor.profile.quantities)
	elif actor is PSXHorrorPlayer:
		settings.walk_speed = actor.profile.walk_speed; settings.run_speed = settings.walk_speed * actor.profile.run_multiplier; settings.maximum_health = actor.profile.maximum_health; settings.inventory_capacity = actor.profile.inventory_capacity
		if actor is PSXAction3DPlayer: settings.gravity = actor.profile.gravity; settings.jump_height = pow(actor.profile.jump_speed, 2) / (2 * settings.gravity)
	settings.starting_health = settings.maximum_health
	if actor is PSXShmupPlayer: settings.starting_lives = actor.profile.lives; settings.focus_speed_multiplier = actor.profile.focus_speed_multiplier
	if actor is PSXDungeonPlayer: settings.maximum_mana = actor.profile.maximum_mana; settings.maximum_stamina = actor.profile.maximum_stamina
	if actor is PSXFPSPlayer:
		settings.field_of_view = actor.profile.field_of_view; settings.mouse_sensitivity = actor.profile.mouse_sensitivity; settings.look_speed = actor.profile.aim_speed; settings.invert_look_y = actor.profile.invert_look_y
	return settings
static func attach_manager(room: Node, game: PSXGameDefinition) -> void:
	room.set_meta("psx_game", game.folder + "/game.tres")
	var actor := room.get_node("Player")
	actor.inventory.show_inventory = game.inventory_enabled
	if actor is PSXSidePlayer or actor is PSXRailPlayer: actor.preset.show_inventory = game.inventory_enabled; ResourceSaver.save(actor.preset, actor.preset.resource_path)
	var manager := room.get_node_or_null("PlayerManager") as PSXPlayerManager
	if manager == null: manager = PSXPlayerManager.new(); manager.name = "PlayerManager"; room.add_child(manager)
	manager.settings = game.player_settings; room.move_child(manager, 0)
	manager.apply_settings(actor)
static func clean_room(room: Node) -> void:
	if room.get("horror_profile") is PSXStealthShooterProfile and room.has_node("Mission"):
		room.get_node("Mission").free()
	if room.get("horror_profile") is PSXRoamProfile and room.has_node("Course"):
		room.get_node("Course").free()
	if room.get("profile") is PSXVectorShmupProfile:
		room.legs.clear(); room.next_scene = ""
	if room.get("profile") is PSXActionRPGProfile: room.mode = 0
	if room.get("profile") is PSXTacticsProfile:
		room.board = room.board.duplicate(true); room.board.enemies.clear(); room.board.enemy_cells.clear(); room.next_scene = ""
	if room.get("profile") is PSXRailShooterProfile:
		var empty_targets: Array[PSXRailTarget] = []; room.targets = empty_targets; room.next_scene = ""
	if room.get("profile") is PSXRhythmProfile: room.chart = room.chart.duplicate(true); room.chart.notes.clear(); room.next_scene = ""
	if room.get("profile") is PSXShmupProfile: room.waves.clear(); room.next_scene = ""
	if room.get("profile") is PSXBrawlerProfile: room.next_scene = ""
	for child in room.get_children():
		var keep := child.name in ["Player", "Entry", "Terrain", "Platforms", "GroundArt", "MovementRail", "CameraRail", "CameraGuide", "CameraPath", "CameraRig", "Cameras", "BoardPreview"] or child is Camera2D or child is Camera3D or child is PSXHorrorCameraZone
		keep = keep or child is PSXAdventureSavePoint
		if child is PSXSideMarker: keep = child.kind == PSXSideMarker.Kind.SAVE
		if child is PSXRailMarker: keep = child.kind == PSXRailMarker.Kind.SAVE
		if child is PSXHorrorInteraction: keep = child.kind in [PSXHorrorInteraction.Kind.SAVE, PSXHorrorInteraction.Kind.STORAGE]
		if child.get_script() == load("res://addons/psx_toolkit/primers/turn_based_rpg/marker.gd"): keep = child.kind in [1, 2]
		if not keep and (child.get_script() != null or child is Area2D or child is Area3D or child is CharacterBody2D or child is CharacterBody3D): room.remove_child(child); child.free()
static func add_room(game: PSXGameDefinition) -> Dictionary:
	var path := game.folder + "/room_2.tscn"; var suffix := 2
	while FileAccess.file_exists(path): suffix += 1; path = game.folder + "/room_%d.tscn" % suffix
	var source := game.folder + "/start_room.tscn"
	if not ResourceLoader.exists(source): source = game.content_folder + "/" + SOURCES[game.genre] + ".tscn"
	var room: Node = load(source).instantiate(); clean_room(room); room.name = "Room%d" % suffix; room.title = "Room %d" % suffix
	if room.get("profile") is PSXArcadeProfile: room.stage_id = StringName("room_%d" % suffix)
	if room.get("profile") is PSXSessionProfile: room.stage_id = "room_%d" % suffix
	if game.genre == "rhythm": ResourceSaver.save(room.chart,path.replace(".tscn","_chart.tres")); room.chart = load(path.replace(".tscn","_chart.tres"))
	if room.get("profile") is PSXTacticsProfile: room.battle_id = "room_%d" % suffix
	if room.get("world") is PSXStageWorld:
		var world: PSXStageWorld = room.world; var entry := PSXStageNode.new(); entry.id = StringName("room_%d" % suffix); entry.title = room.title; entry.scene_path = path; entry.map_position = Vector2i(suffix * 6, 2)
		world.nodes.append(entry); room.stage_id = entry.id; ResourceSaver.save(world, world.resource_path)
	attach_manager(room, game)
	return {"error": SAVE._save(room, path), "path": path}



