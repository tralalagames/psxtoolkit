@tool
extends RefCounted
const BASE = preload("res://addons/psx_toolkit/editor/arcade_builder.gd")
static func generate(folder: String, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var weapon := PSXAdventureWeapon.new(); weapon.damage = 5; weapon.reach = 34
	var gloves := BASE.item(folder, "gloves", "Fighting gloves", 3, "sword", weapon, 1)
	var coins := BASE.item(folder, "coins", "Coins", 2, "coin")
	var action := PSXAdventureHealAction.new(); action.item_id = &"food"; action.healing = 10
	var food := BASE.item(folder, "food", "Street food", 1, "herb", action)
	var profile := PSXBrawlerProfile.new(); profile.maximum_health = 30; profile.walk_speed = 90; profile.run_speed = 135; profile.entry_scene = folder + "/docks.tscn"
	error |= BASE.configure(profile, folder, "brawler", [gloves, food], [1, 2]); profile = load(folder + "/brawler_profile.tres")
	var controls := profile.controls
	for binding in controls.bindings:
		if binding.action == &"pf_item": binding.button = JOY_BUTTON_RIGHT_SHOULDER
	var special := PSXAdventureBinding.new(); special.action = &"bf_special"; special.key = KEY_H; special.button = JOY_BUTTON_B; special.title = "Special attack"; controls.bindings.append(special); error |= ResourceSaver.save(controls, controls.resource_path)
	for second in [false, true]:
		var room := preload("res://addons/psx_toolkit/primers/brawler/stage.gd").new(); room.name = "Foundry" if second else "Docks"; room.profile = profile; room.title = "IRON FOUNDRY" if second else "NEON DOCKS"; room.stage_id = &"foundry" if second else &"docks"; room.next_scene = "" if second else folder + "/foundry.tscn"
		var player: Node2D = load(folder + "/player.tscn").instantiate(); player.position = Vector2(55, 178); room.add_child(player)
		var entry := Marker2D.new(); entry.name = "Entry"; entry.position = player.position; entry.set_meta("psx_id", "entry"); room.add_child(entry)
		var camera := Camera2D.new(); camera.name = "Camera2D"; camera.position = Vector2(213, 120); camera.set_meta("psx_id", "room_camera"); room.add_child(camera)
		for i in 2:
			var arena := preload("res://addons/psx_toolkit/primers/brawler/encounter.gd").new(); arena.name = "Encounter%d" % i; arena.start_x = 180 + i * 420; arena.end_x = arena.start_x + 290; arena.clear_flag = StringName("brawler:%s:arena%d" % [room.stage_id, i]); room.add_child(arena)
			for j in 3:
				var enemy := PSXBrawlerEnemy.new(); enemy.name = "Enemy%d" % j; enemy.position = Vector2(arena.start_x + 130 + j * 35, 150 + j * 20); enemy.maximum_health = 30 if second else 20; enemy.boss = second and i == 1 and j == 1
				if enemy.boss: enemy.maximum_health = 100; enemy.damage = 5; enemy.speed = 28
				enemy.defeated_flag = StringName("brawler:%s:%d:%d" % [room.stage_id, i, j]); enemy.reward = coins; arena.add_child(enemy)
				enemy.collision_layer = 4; enemy.collision_mask = 1
				var feet := CollisionShape2D.new(); feet.shape = RectangleShape2D.new(); feet.shape.size = Vector2(16, 8); enemy.add_child(feet)
		var crate := preload("res://addons/psx_toolkit/primers/brawler/prop.gd").new(); crate.name = "SupplyCrate"; crate.position = Vector2(125, 175); crate.item = food; crate.state_key = StringName("brawler:%s:crate" % room.stage_id); room.add_child(crate)
		error |= BASE.SAVE._save(room, folder + ("/foundry.tscn" if second else "/docks.tscn"))
	return {"error": error, "entry": profile.entry_scene}
