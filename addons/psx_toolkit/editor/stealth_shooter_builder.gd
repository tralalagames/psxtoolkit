@tool
extends RefCounted

const ROOT := "res://addons/psx_toolkit/primers/stealth_shooter/"
const ACTION = preload("res://addons/psx_toolkit/editor/action_3d_builder.gd")
const SET = preload("res://addons/psx_toolkit/editor/stealth_shooter_art.gd")
const TONE = preload("res://addons/psx_toolkit/editor/synth_tone.gd")

static func generate(folder: String, overwrite := false) -> Dictionary:
	var path := folder + "/stealth_profile.tres"
	if FileAccess.file_exists(path) and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var caster := PSXItem.new()
	caster.id = &"pulse_caster"
	caster.display_name = "Courier pulse caster"
	caster.description = "Unlimited energy. Hold focus to steady the reticle on a nearby drone."
	caster.category = PSXItem.Category.EQUIPMENT
	caster.equipment_kind = PSXItem.EquipmentKind.WEAPON
	caster.icon = preload("res://addons/psx_toolkit/primers/action_adventure/art/bow.svg")
	var weapon := PSXHorrorWeapon.new()
	weapon.automatic = true
	weapon.damage = 18
	weapon.fire_interval = 0.28
	weapon.ammunition = &""
	weapon.tracer_color = SET.GLOW
	caster.behavior = weapon
	var reel := PSXItem.new()
	reel.id = &"signal_reel"
	reel.display_name = "Amber signal reel"
	reel.description = "The last tram's dispatch recording."
	reel.icon = preload("res://addons/psx_toolkit/primers/action_adventure/art/spark.svg")
	var controls := preload("res://addons/psx_toolkit/primers/survival_horror/controls.gd").create()
	for binding in controls.bindings:
		match binding.action:
			&"sh_interact": binding.button = JOY_BUTTON_X
			&"sh_item": binding.button = JOY_BUTTON_LEFT_SHOULDER
			&"sh_view": binding.title = "Recenter camera"
	for row in [["sh_jump","Vault / jump",KEY_SPACE,JOY_BUTTON_A],["ns_crouch","Toggle crouch",KEY_C,JOY_BUTTON_B],["sh_pause","Pause",KEY_ESCAPE,JOY_BUTTON_START]]:
		var binding := PSXAdventureBinding.new()
		binding.action = row[0]
		binding.title = row[1]
		binding.key = row[2]
		binding.button = row[3]
		controls.bindings.append(binding)
	var save := PSXSaveProfile.new()
	save.game_id = "night_signal_" + folder.sha256_text().left(12)
	save.menu_title = "DEPOT DISPATCH LOG"
	var layout := PSXInventoryLayout.create(PSXInventoryLayout.Preset.GRID)
	layout.title = "COURIER SATCHEL"
	layout.sections[0].slot_count = 8
	layout.sections[2].equipment_slots.assign([&"weapon",&"item"])
	layout.sections.remove_at(3)
	var assets := {"controls": controls, "save_profile": save, "inventory_layout": layout, "pulse_caster": caster, "signal_reel": reel}
	for key in assets:
		error |= ResourceSaver.save(assets[key], folder + "/" + key + ".tres")
	if error != OK: return {"error": error}
	var profile := PSXStealthShooterProfile.new()
	profile.controls = load(folder + "/controls.tres")
	profile.save_profile = load(folder + "/save_profile.tres")
	profile.inventory_layout = load(folder + "/inventory_layout.tres")
	profile.starting_items.assign([load(folder + "/pulse_caster.tres")])
	profile.starting_quantities.assign([1])
	profile.combat_view = PSXHorrorProfile.CombatView.SHOULDER
	profile.allow_view_switch = false
	profile.walk_speed = 4.2
	profile.jump_speed = 5.4
	profile.camera_distance = 4.2
	profile.focused_distance = 2.6
	profile.camera_height = 1.66
	profile.shoulder_fov = 65
	profile.transition = PSXTransition.new()
	profile.entry_scene = folder + "/depot.tscn"
	profile.pulse_sound = TONE.create(570,100,0.15,0.1)
	profile.switch_sound = TONE.create(390,820,0.22,0.02)
	profile.alarm_sound = TONE.create(240,550,0.36,0.08)
	error |= ResourceSaver.save(profile, path)
	if error != OK: return {"error": error}
	profile = load(path)
	error |= ACTION.SAVE._save(SET.courier(),folder + "/explorer.tscn")
	var player := ACTION._player(profile, folder, preload(ROOT + "player.gd").new())
	player.combat.set_script(preload(ROOT + "combat.gd"))
	error |= ACTION.SAVE._save(player,folder + "/player.tscn")
	error |= ACTION.SAVE._save(_room(folder, profile),profile.entry_scene)
	return {"error": error, "entry": profile.entry_scene, "profile": path}

static func _room(folder: String, profile: PSXStealthShooterProfile) -> Node3D:
	var room := preload(ROOT + "room.gd").new()
	room.name = "NightSignal"
	room.title = "Night Signal"
	room.horror_profile = profile
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("25334c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c2d2df")
	env.ambient_light_energy = 0.76
	world.environment = env
	room.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52,-32,5)
	light.light_energy = 0.95
	room.add_child(light)
	var cameras := preload(ROOT + "camera.gd").new()
	cameras.name = "Cameras"
	room.add_child(cameras)
	var view := Camera3D.new()
	view.name = "FollowCamera"
	view.near = 0.08
	view.set_meta("psx_id","room_camera")
	room.add_child(view)
	cameras.shoulder = view
	cameras.fallback = view
	var player: Node3D = load(folder + "/player.tscn").instantiate()
	player.position = Vector3(0,0.04,13.3)
	room.add_child(player)
	var entry := Marker3D.new()
	entry.name = "Entry"
	entry.set_meta("psx_id","entry")
	entry.position = player.position
	room.add_child(entry)
	var mission := Node3D.new()
	mission.name = "Mission"
	room.add_child(mission)
	SET.architecture(room, mission)
	var logbook := ACTION.HORROR._marker(room,"SaveTerminal","Save dispatch log",Vector3(3,0,13),PSXHorrorInteraction.Kind.SAVE,SET.GLOW)
	logbook.chapter = "Night Signal / Tram depot"
	var relay := ACTION.HORROR._marker(mission,"Relay","Raise archive shutter",Vector3(-9,0,4),PSXHorrorInteraction.Kind.PUZZLE,SET.GLOW)
	relay.completion_flag = &"night:relay"
	relay.success_text = "Archive shutter opening"
	var reel := ACTION.HORROR._marker(mission,"Reel","Recover signal reel",Vector3(8,0,-12),PSXHorrorInteraction.Kind.PICKUP,SET.AMBER)
	reel.item = load(folder + "/signal_reel.tres")
	reel.required_flags.assign([relay.completion_flag])
	reel.completion_flag = &"night:reel"
	reel.text = "Release the archive shutter first."
	SET.disc(reel,"RecordingSpool",Vector3.UP*1.2,0.38,0.19,SET.AMBER)
	var exit := ACTION.HORROR._marker(mission,"Departure","Board last tram",Vector3(-7,0,-15),PSXHorrorInteraction.Kind.PUZZLE,SET.GLOW)
	exit.required_flags.assign([reel.completion_flag])
	exit.completion_flag = &"night:extracted"
	exit.text = "The signal reel is still in the archive."
	for marker in [logbook, relay, reel, exit]: marker.show_world_label = false
	_patrol(mission,"ConcourseEye",Vector3(-2,0,3),Vector3(8,0,0))
	_patrol(mission,"ArchiveEye",Vector3(-2.7,0,-7),Vector3(-7.3,0,0))
	return room

static func _patrol(parent: Node3D, id: String, start: Vector3, leg: Vector3) -> void:
	var drone := preload(ROOT + "patrol.gd").new()
	drone.name = id
	drone.set_meta("psx_id", id)
	drone.position = start
	drone.rotation.y = atan2(leg.x,leg.z)
	drone.route = PackedVector3Array([Vector3.ZERO,leg])
	drone.maximum_health = 54
	drone.speed = 1.35
	drone.damage = 12
	drone.detection_radius = 7.8
	drone.attack_interval = 1.3
	drone.projectile_speed = 8
	drone.defeated_flag = StringName("night:" + id)
	drone.collision_layer = 4
	drone.collision_mask = 1 | 2
	ACTION.BOX._shape(drone, Vector3(1.28,0.85,1.0), Vector3.UP*1.25)
	SET.disc(drone,"Carapace",Vector3.UP*1.36,0.72,0.39,SET.INK)
	SET.disc(drone,"Trim",Vector3.UP*1.18,0.67,0.1,SET.BRASS)
	SET.ART.box(drone,"Optic",Vector3(0,1.3,0.59),Vector3(0.52,0.24,0.2),SET.GLOW)
	for x: float in [-0.78,0.78]:
		SET.disc(drone,"Fan",Vector3(x,1.33,0),0.28,0.18,SET.TILE)
	parent.add_child(drone)
