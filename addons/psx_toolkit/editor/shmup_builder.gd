@tool
extends RefCounted
const BASE = preload("res://addons/psx_toolkit/editor/arcade_builder.gd")
static func generate(folder: String, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var gun := PSXSideWeapon.new(); gun.mode = PSXSideWeapon.Mode.GUN; gun.damage = 1; gun.cooldown = 0.12
	var laser := BASE.item(folder, "pulse", "Pulse cannon", 3, "bow", gun, 1)
	var score := BASE.item(folder, "score", "Score", 2, "coin")
	var bomb := BASE.item(folder, "bomb", "Screen bomb", 0, "spark")
	var power := BASE.item(folder, "power", "Power chip", 0, "key")
	var profile := PSXShmupProfile.new(); profile.maximum_health = 3; profile.walk_speed = 130; profile.entry_scene = folder + "/channel.tscn"
	error |= BASE.configure(profile, folder, "shmup", [laser, bomb], [1, 3], false); profile = load(folder + "/shmup_profile.tres")
	for second in [false, true]:
		var room := preload("res://addons/psx_toolkit/primers/shmup/stage.gd").new(); room.name = "Citadel" if second else "Channel"; room.profile = profile; room.title = "STAR CITADEL" if second else "STAR CHANNEL"; room.stage_id = &"citadel" if second else &"channel"; room.score_item = score; room.power_item = power; room.next_scene = "" if second else folder + "/citadel.tscn"
		for i in 4:
			var wave := PSXShmupWave.new(); wave.at_seconds = 2 + i * 6; wave.count = 1 if i == 3 else 3; wave.hit_points = (90 if second else 65) if i == 3 else 3; wave.boss = i == 3; wave.pattern = i % 3; wave.score = 2000 if wave.boss else 100; wave.drops_power = i < 2; wave.speed = 35 if wave.boss else 48
			var path := folder + "/%s_wave_%d.tres" % [room.stage_id, i]; error |= ResourceSaver.save(wave, path); room.waves.append(load(path))
		room.add_child(load(folder + "/player.tscn").instantiate())
		var entry := Marker2D.new(); entry.name = "Entry"; entry.set_meta("psx_id", "entry"); entry.position = room.orient(Vector2(55,120)); room.add_child(entry)
		var camera := Camera2D.new(); camera.name = "Camera2D"; camera.position = Vector2(213,120); camera.set_meta("psx_id", "room_camera"); room.add_child(camera)
		error |= BASE.SAVE._save(room, folder + ("/citadel.tscn" if second else "/channel.tscn"))
	return {"error": error, "entry": profile.entry_scene}
