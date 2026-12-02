@tool
extends RefCounted
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
const ITEMS = preload("res://addons/psx_toolkit/editor/arcade_builder.gd")
const BOX = preload("res://addons/psx_toolkit/editor/rail_builder.gd")
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
const HORROR = preload("res://addons/psx_toolkit/editor/horror_builder.gd")
static func generate(folder: String, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var sword := PSXDungeonWeapon.new(); sword.damage = 18; sword.range_metres = 2.3; sword.fire_interval = 0.55; sword.magazine_size = 0; sword.ammunition = &""
	var blade := ITEMS.item(folder, "blade", "Pilgrim blade", 3, "sword", sword, 1)
	var heal := PSXAdventureHealAction.new(); heal.item_id = &"tonic"; heal.healing = 35
	var tonic := ITEMS.item(folder, "tonic", "Life tonic", 1, "herb", heal)
	var restore := PSXDungeonRestore.new(); restore.item_id = &"ether"; restore.amount = 20
	var ether := ITEMS.item(folder, "ether", "Mana draught", 1, "spark", restore)
	var fire := PSXDungeonSpell.new(); fire.item_id = &"ember"; fire.damage = 25; fire.mana_cost = 6; fire.tint = Color("f3a974")
	var ember := ITEMS.item(folder, "ember", "Ember bolt", 3, "spark", fire, 3)
	var ice := PSXDungeonSpell.new(); ice.item_id = &"frost"; ice.damage = 35; ice.mana_cost = 9; ice.projectile_speed = 9
	var frost := ITEMS.item(folder, "frost", "Frost orb", 3, "spark", ice, 3)
	var armor := PSXAdventureArmor.new(); armor.defense = 4
	var mail := ITEMS.item(folder, "mail", "Hidden chainmail", 3, "armor", armor, 2)
	var key := ITEMS.item(folder, "crypt_key", "Crypt key", 0, "key")
	var relic := ITEMS.item(folder, "relic", "Dawn relic", 0, "key")
	var coins := ITEMS.item(folder, "coins", "Gold", 2, "coin")
	var items := {"blade": blade, "tonic": tonic, "ether": ether, "ember": ember, "frost": frost, "mail": mail, "key": key, "relic": relic, "coins": coins}
	var profile := PSXDungeonProfile.new(); profile.walk_speed = 3.1; profile.run_multiplier = 1.4; profile.maximum_health = 80; profile.jump_speed = 5; profile.pitch_limit_degrees = 80; profile.field_of_view = 75; profile.zoom_field_of_view = 75; profile.combat_view = 1; profile.allow_view_switch = false; profile.inventory_capacity = 24; profile.stack_limits = {"tonic": 9, "ether": 9, "coins": 99999}; profile.starting_items.assign([blade, tonic, ether, ember, coins]); profile.starting_quantities.assign([1, 2, 2, 1, 10]); profile.entry_scene = folder + "/vestibule.tscn"
	if ResourceLoader.exists("res://examples/timeline/workshop.tscn"): profile.menu_scene = "res://examples/timeline/workshop.tscn"; profile.menu_caption = "Return to workshop"
	var controls: PSXSideControls = preload("res://addons/psx_toolkit/primers/survival_horror/controls.gd").create()
	for binding in controls.bindings:
		if binding.action == &"sh_interact": binding.button = JOY_BUTTON_X
		if binding.action == &"sh_aim": binding.title = "Block"
		if binding.action == &"sh_view": binding.button = JOY_BUTTON_INVALID
	for row in [["sh_jump", "Jump", KEY_SPACE, JOY_BUTTON_A], ["sh_pause", "Pause", KEY_ESCAPE, JOY_BUTTON_START], ["fps_reload", "Unused reload action", KEY_NONE, JOY_BUTTON_INVALID], ["fps_previous", "Previous spell", KEY_U, JOY_BUTTON_LEFT_SHOULDER], ["fps_next", "Next spell", KEY_O, JOY_BUTTON_RIGHT_SHOULDER], ["dg_cast", "Cast equipped spell", KEY_I, JOY_BUTTON_Y]]:
		var binding := PSXAdventureBinding.new(); binding.action = row[0]; binding.title = row[1]; binding.key = row[2]; binding.button = row[3]; controls.bindings.append(binding)
	error |= ResourceSaver.save(controls, folder + "/controls.tres"); profile.controls = load(folder + "/controls.tres")
	var save := PSXSaveProfile.new(); save.game_id = "dungeon_" + folder.sha256_text().left(12); save.currency_id = &"coins"; save.currency_title = "Gold"; save.menu_title = "MEMORY SHRINE"
	error |= ResourceSaver.save(save, folder + "/save_profile.tres"); profile.save_profile = load(folder + "/save_profile.tres")
	var transition := PSXTransition.new(); transition.duration = 0.5; error |= ResourceSaver.save(transition, folder + "/transition.tres"); profile.transition = load(folder + "/transition.tres")
	var layout := PSXInventoryLayout.create(PSXInventoryLayout.Preset.CATEGORIZED); layout.title = "PILGRIM'S PACK"
	error |= ResourceSaver.save(layout, folder + "/inventory_layout.tres"); profile.inventory_layout = load(folder + "/inventory_layout.tres")
	error |= ResourceSaver.save(profile, folder + "/dungeon_profile.tres"); profile = load(folder + "/dungeon_profile.tres")
	error |= SAVE._save(_player(profile), folder + "/player.tscn")
	for crypt in [false, true]: error |= SAVE._save(_room(profile, folder, items, crypt), folder + ("/crypt.tscn" if crypt else "/vestibule.tscn"))
	return {"error": error, "entry": profile.entry_scene}
static func _player(profile: PSXDungeonProfile) -> PSXDungeonPlayer:
	var player := PSXDungeonPlayer.new(); player.name = "Player"; player.profile = profile; player.set_meta("psx_id", "hero"); player.collision_layer = 2; player.collision_mask = 1 | 4; player.floor_snap_length = 0.2; player.safe_margin = 0.02
	BOX._shape(player, Vector3(0.6, 1.75, 0.6), Vector3.UP * 0.875)
	player.health = PSXAdventureHealth.new(); player.inventory = PSXHorrorInventory.new(); player.inventory.profile = profile; player.inventory.layout = profile.inventory_layout; player.inventory.starting_items = profile.starting_items; player.inventory.starting_quantities = profile.starting_quantities; player.inventory.starter_grant_key = StringName("dungeon:starter:" + profile.save_profile.game_id)
	player.equipment = PSXAdventureEquipment.new(); player.input_source = PSXSideInput.new(); player.input_source.profile = profile.controls; player.combat = PSXDungeonCombat.new()
	for row in [["Health", player.health], ["Inventory", player.inventory], ["Equipment", player.equipment], ["InputSource", player.input_source], ["Combat", player.combat]]: row[1].name = row[0]; player.add_child(row[1])
	player.visual = Node3D.new(); player.visual.name = "Visual"; player.add_child(player.visual); return player
static func _room(profile: PSXDungeonProfile, folder: String, items: Dictionary, crypt: bool) -> Node3D:
	var room := Node3D.new(); room.name = "Crypt" if crypt else "Vestibule"; room.set_script(load("res://addons/psx_toolkit/primers/dungeon/room.gd")); room.horror_profile = profile; room.title = "DAWN CRYPT" if crypt else "SUNKEN VESTIBULE"
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("171828"); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("bfb6bc"); env.environment.ambient_light_energy = 0.55; room.add_child(env)
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-70, -25, 0); light.light_energy = 0.8; room.add_child(light)
	BOX._box(room, "Floor", Vector3(0, -0.5, 0), Vector3(18, 1, 24), Color("666267"))
	for x in [-9, 9]: BOX._box(room, "Wall", Vector3(x, 2, 0), Vector3(0.4, 4, 24), Color("5d5967"))
	for z in [-12, 12]: BOX._box(room, "Wall", Vector3(0, 2, z), Vector3(18, 4, 0.4), Color("5d5967"))
	for z in [-7, -1, 5]:
		for x in [-5, 5]:
			BOX._box(room, "Pillar", Vector3(x, 1.7, z), Vector3(1.1, 3.4, 1.1), Color("8e8382"))
			ART.box(room, "Torch", Vector3(x, 2.4, z + 0.65), Vector3(0.18, 0.35, 0.18), Color("e8b974"))
	var cameras := PSXFPSCamera.new(); cameras.name = "Cameras"; room.add_child(cameras)
	var eye := Camera3D.new(); eye.name = "EyeCamera"; eye.near = 0.05; eye.set_meta("psx_id", "room_camera"); room.add_child(eye); cameras.shoulder = eye; cameras.fallback = eye
	var view := Node3D.new(); view.name = "ViewWeapon"; eye.add_child(view); ART.box(view, "Blade", Vector3(0.28, -0.08, -0.45), Vector3(0.035, 0.65, 0.05), Color("b9c7c9")); ART.box(view, "Guard", Vector3(0.28, -0.35, -0.45), Vector3(0.22, 0.04, 0.06), Color("baa47a"))
	var player: Node3D = load(folder + "/player.tscn").instantiate(); player.position = Vector3(0, 0.1, 8); room.add_child(player)
	var entry := Marker3D.new(); entry.name = "Entry"; entry.position = player.position; entry.set_meta("psx_id", "entry"); room.add_child(entry)
	var shrine := HORROR._marker(room, "Shrine", "Save at memory shrine", Vector3(2, 0, 8), 3, Color("81b9c1")); shrine.chapter = "Chapter 1: Beneath the drowned city"
	var door := HORROR._marker(room, "Exit", "Return to vestibule" if crypt else "Open the dawn crypt", Vector3(0, 0, -10), 2, Color("ad9878")); door.destination = folder + ("/vestibule.tscn" if crypt else "/crypt.tscn")
	if not crypt:
		door.required_item = &"crypt_key"; door.consume_item = false; door.text = "A crypt key is needed."
		_marker(room, "Key", "Take crypt key", Vector3(-3, 0, -8), items.key, &"dungeon:key_taken")
		_marker(room, "Frost", "Learn frost orb", Vector3(3, 0, 3), items.frost, &"dungeon:frost_taken")
		var lever := HORROR._marker(room, "SecretLever", "Inspect cracked stone", Vector3(-7, 0, 3), 1, Color("88818b")); lever.completion_flag = &"dungeon:secret_open"; lever.success_text = "Stone slides aside nearby..."
		var seal := StaticBody3D.new(); seal.name = "SecretWall"; seal.set_script(load("res://addons/psx_toolkit/primers/dungeon/seal.gd")); seal.open_flag = &"dungeon:secret_open"; seal.position = Vector3(-6.7, 1.2, 0.5); BOX._shape(seal, Vector3(3.5, 2.4, 0.5)); ART.box(seal, "Stone", Vector3.ZERO, Vector3(3.5, 2.4, 0.5), Color("5d5967")); room.add_child(seal)
		var cache := _marker(room, "SecretMail", "Take hidden chainmail", Vector3(-7, 0, -1), items.mail, &"dungeon:mail_taken"); cache.required_flags.assign([&"dungeon:secret_open"])
		var finish := HORROR._marker(room, "Altar", "Restore dawn relic", Vector3(-2, 0, 9), 1, Color("b1c3a0")); finish.required_item = &"relic"; finish.consume_item = false; finish.completion_flag = &"dungeon:complete"; finish.text = "Recover the relic from the crypt guardian."; finish.success_text = "Dawn returns to the drowned city."
		_enemy(room, "Sentinel", Vector3(0, 0, -3), 55, &"dungeon:sentinel", 20, false)
	else:
		_marker(room, "Ether", "Take mana draught", Vector3(-2, 0, 5), items.ether, &"dungeon:ether_taken")
		_enemy(room, "CryptKnight", Vector3(-3, 0, 0), 65, &"dungeon:knight", 20, false)
		_enemy(room, "Guardian", Vector3(0, 0, -7), 150, &"dungeon:guardian", 45, true)
		var relic := _marker(room, "Relic", "Recover dawn relic", Vector3(2, 0, -9), items.relic, &"dungeon:relic_taken"); relic.required_flags.assign([&"dungeon:guardian"]); relic.text = "Defeat the guardian first."
	for child in room.get_children():
		if child is PSXHorrorInteraction: child.show_world_label = false
	return room
static func _marker(room: Node3D, name: String, caption: String, at: Vector3, item: PSXItem, flag: StringName) -> PSXHorrorInteraction:
	var marker := HORROR._marker(room, name, caption, at, 0, Color("b5ac79")); marker.item = item; marker.completion_flag = flag; return marker
static func _enemy(room: Node3D, name: String, at: Vector3, hp: int, flag: StringName, xp: int, ranged: bool) -> void:
	var enemy := PSXDungeonEnemy.new(); enemy.name = name; enemy.position = at; enemy.maximum_health = hp; enemy.defeated_flag = flag; enemy.experience = xp; enemy.ranged = ranged; enemy.detection_radius = 8; enemy.speed = 1.1; enemy.damage = 12; enemy.projectile_speed = 6; enemy.attack_interval = 1.6; enemy.collision_layer = 4; enemy.collision_mask = 1 | 2 | 4
	BOX._shape(enemy, Vector3(0.8, 1.8, 0.8), Vector3.UP * 0.9)
	var character := PSXRPGCharacter.new(); character.color = Color("7c7188") if not ranged else Color("ab8d70"); enemy.add_child(ART.character(character)); room.add_child(enemy)
