@tool
extends RefCounted
const RPG = preload("res://addons/psx_toolkit/editor/rpg_builder.gd")
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
static func generate(folder: String, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var result := RPG.generate(folder,true,overwrite)
	if result.error != OK: return result
	var source: PSXRPGProfile = load(folder + "/rpg_profile.tres"); var profile := PSXTacticsProfile.new()
	for property in source.get_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE and property.name != "script": profile.set(property.name,source.get(property.name))
	profile.title = "Ashen Standard"; profile.entry_scene = folder + "/crossing.tscn"; profile.save_profile.game_id = "tactics_" + folder.sha256_text().left(12); ResourceSaver.save(profile.save_profile,profile.save_profile.resource_path)
	if ResourceLoader.exists("res://examples/timeline/workshop.tscn"): profile.menu_scene = "res://examples/timeline/workshop.tscn"
	for i in 3:
		var job := PSXTacticsJob.new(); job.title = ["Vanguard","Arcanist","Ranger"][i]; job.movement = 3 if i < 2 else 4; job.attack_range = 3 if i == 2 else 1; job.climb = 1 if i < 2 else 2
		ResourceSaver.save(job,folder + "/job_%d.tres" % i); profile.jobs.append(load(folder + "/job_%d.tres" % i))
	profile.enemy_job = PSXTacticsJob.new(); ResourceSaver.save(profile.enemy_job,folder + "/enemy_job.tres"); profile.enemy_job = load(folder + "/enemy_job.tres")
	var pause := PSXAdventureBinding.new(); pause.action = &"pf_pause"; pause.key = KEY_ESCAPE; pause.button = JOY_BUTTON_START; pause.title = "Load / pause"; profile.controls.bindings.append(pause); ResourceSaver.save(profile.controls,profile.controls.resource_path)
	var error := ResourceSaver.save(profile,folder + "/tactics_profile.tres"); profile = load(folder + "/tactics_profile.tres")
	var player: Node = RPG._player(profile,true); var components := {}
	for key in ["profile","party","health","inventory","equipment","input_source","explorer","visual"]: components[key] = player.get(key)
	player.set_script(load("res://addons/psx_toolkit/primers/tactics/player.gd"))
	for key in components: player.set(key,components[key])
	player.visual.hide(); player.inventory.starter_grant_key = StringName("rpg:starter:" + profile.save_profile.game_id); error |= SAVE._save(player,folder + "/player.tscn")
	for second in [false,true]:
		var board := PSXTacticsBoard.new(); board.blocked.assign([Vector2i(3,2),Vector2i(3,3),Vector2i(3,4)]); board.enemies.assign([load(folder+"/character_bramble.tres"),load(folder+"/character_kite.tres"),load(folder+("/character_guardian.tres" if second else "/character_bramble.tres"))]); board.enemy_cells.assign([Vector2i(5,1),Vector2i(6,3),Vector2i(6,5)])
		board.elevations.resize(board.width*board.depth)
		for y in board.depth:
			for x in board.width: board.elevations[y*board.width+x] = 1 if x >= 5 else 0
		board.reward_xp = 45 if second else 25; board.reward_gold = 80 if second else 40
		var id := "citadel" if second else "crossing"; error |= ResourceSaver.save(board,folder + "/board_"+id+".tres")
		var room := Node3D.new(); room.name = id.capitalize(); room.set_script(load("res://addons/psx_toolkit/primers/tactics/board.gd")); room.profile = profile; room.board = load(folder+"/board_"+id+".tres"); room.title = "ASHEN CITADEL" if second else "ASHEN CROSSING"; room.battle_id = id; room.next_scene = "" if second else folder + "/citadel.tscn"
		var preview := Node3D.new(); preview.name = "BoardPreview"; preview.set_script(load("res://addons/psx_toolkit/editor/tactics_preview.gd")); room.add_child(preview)
		room.add_child(load(folder+"/player.tscn").instantiate())
		var entry := Marker3D.new(); entry.name = "Entry"; entry.set_meta("psx_id","entry"); room.add_child(entry)
		var camera := Camera3D.new(); camera.name = "Camera3D"; camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 17; camera.position = Vector3(10,14,13); room.add_child(camera); camera.look_at_from_position(camera.position,Vector3(1,0,0)); camera.h_offset = 2; camera.set_meta("psx_id","room_camera")
		var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("1c2639"); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.7; room.add_child(env)
		var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-60,-25,0); room.add_child(light)
		error |= SAVE._save(room,folder+"/"+id+".tscn")
	return {"error":error,"entry":profile.entry_scene}
