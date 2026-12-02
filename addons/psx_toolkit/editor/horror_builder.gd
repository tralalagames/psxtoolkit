@tool
extends RefCounted
const BASE := "res://addons/psx_toolkit/primers/survival_horror/"
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
const BOX = preload("res://addons/psx_toolkit/editor/rail_builder.gd")
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
static func generate(folder: String, overwrite := false) -> Dictionary:
	if FileAccess.file_exists(folder + "/horror_profile.tres") and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var items := {}
	for row in [["handgun", "Service pistol", 3, 1, "bow"], ["handgun_ammo", "Pistol rounds", 1, 0, "spark"], ["herb", "First aid", 1, 0, "herb"], ["fuse", "Ceramic fuse", 0, 0, "key"], ["ward_key", "Ward key", 0, 0, "key"], ["archive", "Research archive", 0, 0, "book"]]:
		var item := PSXItem.new(); item.id = row[0]; item.display_name = row[1]; item.category = row[2]; item.equipment_kind = row[3]
		item.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/" + ("key" if row[4] == "book" else row[4]) + ".svg")
		match item.id:
			&"handgun":
				var gun := PSXHorrorWeapon.new(); gun.damage = 25; item.behavior = gun
				item.description = "Hold aim, then fire. Uses one pistol round per shot. Switch aim view with V / Y."
			&"herb":
				var action := PSXAdventureHealAction.new(); action.item_id = item.id; action.title = "first aid"; action.healing = 45; item.behavior = action
				item.description = "Restores 45 HP. Up to three fit in one slot."
			&"handgun_ammo": item.description = "Up to 30 rounds occupy one slot. Stored rounds can be retrieved at an item box."
			&"fuse": item.description = "Install this in the broken power panel."
			&"ward_key": item.description = "Unlock the research ward after restoring power."
			&"archive": item.description = "The ward's missing research. The specimen has been contained."
		error |= ResourceSaver.save(item, folder + "/" + row[0] + ".tres"); items[row[0]] = load(folder + "/" + row[0] + ".tres")
	var profile := PSXHorrorProfile.new()
	if ResourceLoader.exists("res://examples/timeline/workshop.tscn"): profile.menu_scene = "res://examples/timeline/workshop.tscn"; profile.menu_caption = "Return to workshop"
	profile.starting_items.assign([items.handgun, items.handgun_ammo, items.herb]); profile.starting_quantities.assign([1, 18, 2])
	var controls: PSXSideControls = preload(BASE + "controls.gd").create()
	error |= ResourceSaver.save(controls, folder + "/controls.tres"); profile.controls = load(folder + "/controls.tres")
	var save := PSXSaveProfile.new(); save.game_id = "horror_" + folder.sha256_text().left(12); save.currency_id = &"handgun_ammo"; save.currency_title = "Rounds"; save.menu_title = "WARD RECORDS"
	error |= ResourceSaver.save(save, folder + "/save_profile.tres"); profile.save_profile = load(folder + "/save_profile.tres")
	var transition := PSXTransition.new(); transition.duration = 0.45
	error |= ResourceSaver.save(transition, folder + "/door_transition.tres"); profile.transition = load(folder + "/door_transition.tres")
	var layout := PSXInventoryLayout.new(); layout.title = "FIELD CASE"; layout.background = Color("101a1d")
	layout.sections.append(PSXInventoryLayout._grid("CASE / 8 SLOTS", Vector2i(8, 26), 8, 4, 38, PSXInventorySection.Filter.ALL))
	layout.sections.append(PSXInventoryLayout._panel("INSPECT", PSXInventorySection.Kind.DETAILS, Vector2i(188, 26), Vector2i(230, 148)))
	var equipped := PSXInventoryLayout._grid("READY", Vector2i(8, 157), 2, 2, 36, PSXInventorySection.Filter.ALL); equipped.kind = PSXInventorySection.Kind.EQUIPMENT; equipped.equipment_slots.assign([&"weapon", &"item"]); layout.sections.append(equipped)
	error |= ResourceSaver.save(layout, folder + "/inventory_layout.tres"); profile.inventory_layout = load(folder + "/inventory_layout.tres")
	profile.entry_scene = folder + "/entrance.tscn"
	error |= ResourceSaver.save(profile, folder + "/horror_profile.tres"); profile = load(folder + "/horror_profile.tres")
	error |= SAVE._save(_model(false), folder + "/survivor.tscn")
	error |= SAVE._save(_model(true), folder + "/specimen.tscn")
	error |= SAVE._save(_player(profile, folder), folder + "/player.tscn")
	for lab in [false, true]: error |= SAVE._save(_room(profile, folder, items, lab), folder + ("/ward.tscn" if lab else "/entrance.tscn"))
	return {"error": error, "entry": profile.entry_scene, "profile": folder + "/horror_profile.tres"}
static func _model(enemy: bool) -> Node3D:
	var definition := PSXRPGCharacter.new(); definition.color = Color("77704e") if enemy else Color("527b7e")
	var model := ART.character(definition)
	if enemy:
		ART.box(model, "Growth", Vector3(0.38, 1.1, 0), Vector3(0.4, 0.7, 0.5), Color("976452"))
	else:
		ART.box(model, "Arm", Vector3(-0.32, 1.05, 0.35), Vector3(0.18, 0.18, 0.7), Color("527b7e"))
		ART.box(model, "Pistol", Vector3(-0.32, 1.18, 0.7), Vector3(0.15, 0.18, 0.45), Color("30383b"))
	return model
static func _player(profile: PSXHorrorProfile, folder: String, player := PSXHorrorPlayer.new(), combat := PSXHorrorCombat.new()) -> PSXHorrorPlayer:
	player.name = "Player"; player.profile = profile; player.set_meta("psx_id", "hero")
	player.collision_layer = 2; player.collision_mask = 1 | 4; player.floor_snap_length = 0.2; player.safe_margin = 0.02
	BOX._shape(player, Vector3(0.55, 1.7, 0.55), Vector3.UP * 0.85)
	player.health = PSXAdventureHealth.new(); player.inventory = PSXHorrorInventory.new(); player.inventory.profile = profile
	player.inventory.layout = profile.inventory_layout; player.inventory.starting_items = profile.starting_items; player.inventory.starting_quantities = profile.starting_quantities; player.inventory.starter_grant_key = StringName("horror:starter:" + profile.save_profile.game_id)
	player.equipment = PSXAdventureEquipment.new(); player.input_source = PSXSideInput.new(); player.input_source.profile = profile.controls; player.combat = combat
	for row in [["Health", player.health], ["Inventory", player.inventory], ["Equipment", player.equipment], ["InputSource", player.input_source], ["Combat", player.combat]]: row[1].name = row[0]; player.add_child(row[1])
	player.visual = load(folder + "/survivor.tscn").instantiate(); player.visual.name = "Visual"; player.add_child(player.visual)
	return player
static func _room(profile: PSXHorrorProfile, folder: String, items: Dictionary, lab: bool) -> Node3D:
	var room := Node3D.new(); room.name = "ResearchWard" if lab else "EntranceHall"; room.set_script(load(BASE + "room.gd")); room.horror_profile = profile; room.title = "RESEARCH WARD" if lab else "ENTRANCE HALL"
	var env := WorldEnvironment.new(); var environment := Environment.new(); environment.background_mode = Environment.BG_COLOR; environment.background_color = Color("11191d"); environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; environment.ambient_light_color = Color("9eb1ab"); environment.ambient_light_energy = 0.65; env.environment = environment; room.add_child(env)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-55, -30, 0); light.light_color = Color("acc5c6"); light.light_energy = 0.8; room.add_child(light)
	BOX._box(room, "Floor", Vector3(0, -0.5, 0), Vector3(20, 1, 18), Color("343c3c"))
	for x in [-10, 10]: BOX._box(room, "Wall", Vector3(x, 1, 0), Vector3(0.4, 2, 18), Color("4c5550"))
	for z in [-9, 9]: BOX._box(room, "Wall", Vector3(0, 1, z), Vector3(20, 2, 0.4), Color("4c5550"))
	for x in range(-9, 10, 2):
		for z in range(-8, 9, 2): ART.box(room, "Tile", Vector3(x, 0.003, z), Vector3(1.92, 0.01, 1.92), Color("3d4846") if (x + z) % 4 else Color("4a514a"))
	for x in [-8, 8]:
		BOX._box(room, "Column", Vector3(x, 1.5, 0), Vector3(0.8, 3, 0.8), Color("778078"))
		var lamp := OmniLight3D.new(); lamp.position = Vector3(x, 2, 0); lamp.light_color = Color("c1a576"); lamp.omni_range = 5; lamp.light_energy = 1.5; room.add_child(lamp)
	BOX._box(room, "ExaminationTable" if lab else "ReceptionDesk", Vector3(-3, 0.6, 0), Vector3(3, 1.2, 1.2), Color("665b4a"))
	var cameras := PSXHorrorCameras.new(); cameras.name = "Cameras"; room.add_child(cameras)
	for index in 2:
		var zone := PSXHorrorCameraZone.new(); zone.name = "CameraZone%d" % (index + 1); zone.position = Vector3(0, 1, 4.5 if index == 0 else -4.5); zone.extent = Vector3(20, 6, 9); room.add_child(zone)
		var camera := Camera3D.new(); camera.name = "FixedCamera"; camera.fov = 60; zone.add_child(camera)
		camera.position = Vector3(11, 12, 14) - zone.position if index == 0 else Vector3(-11, 10, -13) - zone.position
		camera.look_at_from_position(camera.position, Vector3(0, 0.5, 1 if index == 0 else -3) - zone.position)
		camera.set_meta("psx_id", "room_camera" if index == 0 else "rear_camera")
		zone.camera = camera; cameras.zones.append(zone)
		if index == 0: cameras.fallback = camera
	var shoulder := Camera3D.new(); shoulder.name = "ShoulderCamera"; shoulder.near = 0.08; room.add_child(shoulder); cameras.shoulder = shoulder
	var player: Node3D = load(folder + "/player.tscn").instantiate(); player.position = Vector3(0, 0.1, 3.5); room.add_child(player)
	var spawn := Marker3D.new(); spawn.name = "Entry"; spawn.position = player.position; spawn.set_meta("psx_id", "entry"); room.add_child(spawn)
	var save := _marker(room, "SaveRecorder", "Record progress", Vector3(0, 0, 7), 3, Color("82bdad")); save.chapter = "Chapter 1: The silent ward" if not lab else "Chapter 1: Behind the sealed door"
	_marker(room, "ItemBox", "Item storage", Vector3(-6, 0, 7), 4, Color("bdac80"))
	var door := _marker(room, "Door", "Entrance hall" if lab else "Research ward", Vector3(8, 0, -6), 2, Color("78939b")); door.destination = folder + ("/entrance.tscn" if lab else "/ward.tscn")
	if not lab:
		var fuse := _marker(room, "Fuse", "Take fuse", Vector3(-6, 0, 4), 0, Color("c8b17d")); fuse.item = items.fuse; fuse.completion_flag = &"horror:fuse_taken"
		var key := _marker(room, "WardKey", "Take ward key", Vector3(-6, 0, -5), 0, Color("c8b17d")); key.item = items.ward_key; key.completion_flag = &"horror:key_taken"
		var puzzle := _marker(room, "PowerPanel", "Restore power", Vector3(6, 0, -3), 1, Color("b9775b")); puzzle.required_item = &"fuse"; puzzle.text = "A ceramic fuse is missing from this panel."; puzzle.completion_flag = &"horror:power"
		var lock := _marker(room, "WardLock", "Unlock ward", Vector3(6, 0, -6), 1, Color("ac9365")); lock.required_item = &"ward_key"; lock.consume_item = false; lock.required_flags.assign([&"horror:power"]); lock.text = "The ward needs power and its key."; lock.completion_flag = &"horror:unlocked"
		door.required_flags.assign([&"horror:unlocked"]); door.text = "Restore power and unlock the ward first."
		_enemy(room, folder, "HallSpecimen", Vector3(1, 0.1, -4), 60, &"horror:hall_clear")
	else:
		var ammo := _marker(room, "Rounds", "Take rounds", Vector3(-6, 0, 4), 0, Color("d2c08f")); ammo.item = items.handgun_ammo; ammo.quantity = 12; ammo.completion_flag = &"horror:ammo_taken"
		var archive := _marker(room, "Archive", "Recover archive", Vector3(1, 0, -7), 0, Color("d2c08f")); archive.item = items.archive; archive.required_flags.assign([&"horror:warden_defeated"]); archive.text = "Contain the warden before retrieving the archive."; archive.completion_flag = &"horror:complete"
		_enemy(room, folder, "Warden", Vector3(1, 0.1, -3), 125, &"horror:warden_defeated")
		BOX._box(room, "RaisedPlatform", Vector3(-6, 0.75, -4), Vector3(3, 1.5, 3), Color("616c67"))
		var elevated := _enemy(room, folder, "RaisedSpecimen", Vector3(-6, 1.6, -4), 50, &"horror:raised_clear"); elevated.speed = 0
	return room
static func _marker(room: Node3D, name: String, caption: String, at: Vector3, kind: int, tint: Color) -> PSXHorrorInteraction:
	var marker := PSXHorrorInteraction.new(); marker.name = name; marker.caption = caption; marker.position = at; marker.kind = kind; room.add_child(marker)
	ART.box(marker, "Base", Vector3.UP * 0.3, Vector3(0.8, 0.6, 0.6), tint.darkened(0.3))
	ART.box(marker, "Object", Vector3.UP * 0.8, Vector3(0.55, 0.35, 0.5), tint)
	var label := Label3D.new(); label.text = caption; label.position.y = 1.5; label.font_size = 24; label.pixel_size = 0.015; label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; marker.add_child(label)
	return marker
static func _enemy(room: Node3D, folder: String, name: String, at: Vector3, hp: int, flag: StringName) -> PSXHorrorEnemy:
	var enemy := PSXHorrorEnemy.new(); enemy.name = name; enemy.position = at; enemy.maximum_health = hp; enemy.defeated_flag = flag; enemy.collision_layer = 4; enemy.collision_mask = 1 | 2 | 4; enemy.detection_radius = 6
	BOX._shape(enemy, Vector3(0.8, 1.8, 0.7), Vector3.UP * 0.9); enemy.add_child(load(folder + "/specimen.tscn").instantiate()); room.add_child(enemy)
	return enemy
