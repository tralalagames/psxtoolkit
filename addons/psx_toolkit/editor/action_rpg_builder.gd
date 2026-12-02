@tool
extends RefCounted

const ROOT := "res://addons/psx_toolkit/primers/action_rpg/"
const HORROR = preload("res://addons/psx_toolkit/editor/horror_builder.gd")
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
const BOX = preload("res://addons/psx_toolkit/editor/rail_builder.gd")
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
const ROOM = preload(ROOT + "room.gd")
const ENEMY = preload(ROOT + "enemy.gd")
const AQUA := Color("75ead3")
const GOLD := Color("ffbc68")
const STEEL := Color("324955")

static func generate(folder: String, overwrite := false, double_resolution := false) -> Dictionary:
	if FileAccess.file_exists(folder + "/ward_profile.tres") and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var profile := PSXActionRPGProfile.new()
	profile.entry_scene = folder + "/relay.tscn"
	profile.double_resolution = double_resolution
	profile.walk_speed = 2.2
	profile.run_multiplier = 2.0
	profile.allow_view_switch = false
	profile.controls = preload("res://addons/psx_toolkit/primers/survival_horror/controls.gd").create()
	profile.controls.bindings.assign(profile.controls.bindings.filter(func(binding):
		return binding.action in [&"sh_left", &"sh_right", &"sh_up", &"sh_down", &"sh_run", &"sh_fire", &"sh_interact", &"sh_inventory", &"sh_item"]))
	var command := PSXAdventureBinding.new()
	command.action = &"ar_command"
	command.title = "Field command"
	command.key = KEY_Q
	command.button = JOY_BUTTON_Y
	profile.controls.bindings.append(command)
	profile.inventory_layout = PSXInventoryLayout.create(PSXInventoryLayout.Preset.GRID)
	profile.inventory_layout.title = "FIELD CASE"
	profile.save_profile = PSXSaveProfile.new()
	profile.save_profile.game_id = "action_rpg_" + folder.sha256_text().left(12)
	profile.save_profile.menu_title = "WARD RECORDS"
	profile.transition = PSXTransition.new()
	profile.transition.duration = 0.3
	for field in ["controls", "inventory_layout", "save_profile", "transition"]:
		var path := folder + "/%s.tres" % field
		error = ResourceSaver.save(profile.get(field), path)
		if error != OK: return {"error": error}
		profile.set(field, load(path))
	var pistol := PSXItem.new()
	pistol.id = &"arc_sidearm"
	pistol.display_name = "Arc sidearm"
	pistol.description = "A self-charging field pistol. Hits build command energy."
	pistol.category = PSXItem.Category.EQUIPMENT
	pistol.equipment_kind = PSXItem.EquipmentKind.WEAPON
	pistol.icon = preload("res://addons/psx_toolkit/editor/art/icons/target.svg")
	var gun := PSXHorrorWeapon.new()
	gun.ammunition = &""
	gun.damage = 9
	gun.range_metres = 15
	gun.fire_interval = 0.37
	gun.automatic = true
	pistol.behavior = gun
	error |= ResourceSaver.save(pistol, folder + "/sidearm.tres", ResourceSaver.FLAG_CHANGE_PATH)
	profile.starting_items.assign([load(folder + "/sidearm.tres")])
	profile.starting_quantities.assign([1])
	error |= ResourceSaver.save(profile, folder + "/ward_profile.tres", ResourceSaver.FLAG_CHANGE_PATH)
	if error != OK: return {"error": error}
	profile = load(folder + "/ward_profile.tres")
	var model: Node = load(ROOT + "keiko.tscn").instantiate()
	error |= SAVE._save(model, folder + "/survivor.tscn")
	var hero := HORROR._player(profile, folder, PSXActionRPGPlayer.new(), preload(ROOT + "combat.gd").new())
	error |= SAVE._save(hero, folder + "/player.tscn")
	if error != OK: return {"error": error}
	for arena in [false, true]:
		var path := folder + ("/containment.tscn" if arena else "/relay.tscn")
		error |= SAVE._save(_room(folder, profile, arena), path)
	return {"error": error, "entry": profile.entry_scene}

static func _room(folder: String, profile: PSXActionRPGProfile, arena: bool) -> Node3D:
	var room := ROOM.new()
	room.name = "Containment" if arena else "RelayGallery"
	room.title = "Containment" if arena else "Relay gallery"
	room.profile = profile
	room.mode = ROOM.Mode.CONTAINMENT if arena else ROOM.Mode.RELAY
	var terrain := Node3D.new()
	terrain.name = "Terrain"
	room.add_child(terrain)
	_environment(terrain, arena)
	var rail := Path3D.new()
	rail.name = "CameraRail"
	rail.curve = Curve3D.new()
	var stations := PackedVector3Array([Vector3(-1.4, 8.4, 9.6), Vector3(2.8, 8.1, 12.8), Vector3(4.4, 7.5, 15.2)])
	if arena:
		stations = PackedVector3Array([Vector3(0.8, 12.0, 12.0), Vector3(2.4, 11.6, 14.8), Vector3(4.2, 11.0, 17.2)])
	for i in stations.size():
		var tangent := (stations[mini(i + 1, 2)] - stations[maxi(i - 1, 0)]) / 4.0
		rail.curve.add_point(stations[i], -tangent, tangent)
	room.add_child(rail)
	var cameras := preload(ROOT + "cameras.gd").new()
	cameras.name = "Cameras"
	cameras.rail = rail
	cameras.frame_combat_target = arena
	room.add_child(cameras)
	var camera := Camera3D.new()
	camera.name = "RoomCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.2 if arena else 8.9
	camera.look_at_from_position(rail.curve.sample_baked(rail.curve.get_baked_length() * 0.81), Vector3(0, 0.93, 3))
	camera.current = true
	room.add_child(camera)
	cameras.fallback = camera
	var player: Node3D = load(folder + "/player.tscn").instantiate()
	player.position = Vector3(0, 0.08, 4)
	room.add_child(player)
	var entry := Marker3D.new()
	entry.name = "Entry"
	entry.position = player.position
	entry.set_meta("psx_id", "entry")
	room.add_child(entry)
	if arena:
		_creature(room, "Needle", Vector3(-5, 0.1, -1.5), 1, false)
		_creature(room, "Thorn", Vector3(5, 0.1, -3), 1, false)
		_creature(room, "Spindle", Vector3(0, 0.1, -3.5), 2, true)
		_creature(room, "Runner", Vector3(6, 0.1, 2), 2, false)
		var uplink := _terminal(room, "Uplink", "Transmit sample", Vector3(0, 0, -5.5), GOLD)
		uplink.required_flags.assign([room.clear_flag])
		uplink.text = "The uplink is offline while the chamber is breached."
	else:
		var relay := _terminal(room, "Relay", "Restore relay", Vector3(-5, 0, 0), GOLD)
		relay.kind = PSXHorrorInteraction.Kind.PUZZLE
		relay.completion_flag = room.relay_flag
		relay.success_text = "Power restored  ·  north airlock released"
		var recorder := _terminal(room, "Recorder", "Save field record", Vector3(5, 0, 2), AQUA)
		recorder.kind = PSXHorrorInteraction.Kind.SAVE
		recorder.chapter = "Final Broadcast / Relay gallery"
		var door := _terminal(room, "Airlock", "Enter containment", Vector3(0, 0, -5.4), AQUA)
		door.kind = PSXHorrorInteraction.Kind.DOOR
		door.required_flags.assign([room.relay_flag])
		door.text = "No power. Restore the amber relay."
		door.destination = folder + "/containment.tscn"
	return room

static func _terminal(room: Node3D, id: String, caption: String, at: Vector3, color: Color) -> PSXHorrorInteraction:
	var terminal := HORROR._marker(room, id, caption, at, PSXHorrorInteraction.Kind.NOTE, color)
	var display := ART.box(terminal, "Display", Vector3(0, 1.03, 0), Vector3(0.72, 0.38, 0.13), color)
	display.rotation.x = -0.3
	_illuminate(display)
	return terminal

static func _illuminate(part: MeshInstance3D) -> void:
	part.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

static func _environment(root: Node3D, arena: bool) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("101c29")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c2dbeb")
	env.environment.ambient_light_energy = 0.72
	root.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52, -28, 0)
	light.light_energy = 1.1
	light.shadow_enabled = true
	root.add_child(light)
	BOX._box(root, "Slab", Vector3(0, -0.25, 0), Vector3(22, 0.5, 14), Color("344650"))
	for x in range(-10, 11, 2):
		for z in range(-6, 7, 2):
			var tint := Color("475762") if (x + z) % 4 == 0 else Color("41525b")
			ART.box(root, "Tile", Vector3(x, 0.004, z), Vector3(1.96, 0.015, 1.96), tint)
	for x in [-11.0, 11.0]:
		BOX._box(root, "Kerb", Vector3(x, 0.5, 0), Vector3(0.3, 1, 14), STEEL)
	for z in [-7.0, 7.0]:
		BOX._box(root, "Bulkhead", Vector3(0, 0.4 if z > 0 else 1.25, z), Vector3(22, 0.8 if z > 0 else 2.5, 0.35), STEEL)
	for x in [-8, -5, 5, 8]:
		var glass := Color("677c9f") if arena else Color("53a99d")
		BOX._box(root, "Vat", Vector3(x, 1.25, -6.4), Vector3(1.8, 2.5, 0.8), glass)
		for y in [0.2, 2.3]:
			ART.box(root, "VatBand", Vector3(x, y, -6.4), Vector3(2, 0.18, 1.05), STEEL)
		_illuminate(ART.box(root, "StatusLight", Vector3(x, 1.7, -5.96), Vector3(1.1, 0.09, 0.06), GOLD if arena else AQUA))
	for x in [-1.55, 1.55]:
		BOX._box(root, "Portal", Vector3(x, 1.48, -6.55), Vector3(0.4, 2.96, 0.65), STEEL)
		_illuminate(ART.box(root, "Strip", Vector3(x, 1.48, -6.19), Vector3(0.14, 2.7, 0.06), GOLD if arena else AQUA))
	ART.box(root, "Lintel", Vector3(0, 3.03, -6.55), Vector3(3.5, 0.3, 0.65), STEEL)
	for x in [-7.8, 7.8]:
		for z in [-3, 0, 3]:
			_illuminate(ART.box(root, "Guide", Vector3(x, 0.025, z), Vector3(0.10, 0.014, 2.4), GOLD if arena else AQUA))

static func _creature(room: Node3D, id: String, at: Vector3, wave: int, boss: bool) -> void:
	var enemy := ENEMY.new()
	enemy.name = id
	enemy.position = at
	enemy.wave = wave
	enemy.speed = 1.8 if boss else 2.2
	enemy.maximum_health = 180 if boss else 58
	enemy.detection_radius = 40
	enemy.damage = 12 if boss else 9
	enemy.pulse_radius = 4 if boss else 0
	enemy.collision_mask = 1 | 2 | 4
	BOX._shape(enemy, Vector3(1.1, 1.7, 1.2), Vector3.UP * 0.85)
	var shell := Node3D.new()
	shell.name = "Carapace"
	enemy.add_child(shell)
	var model := Node3D.new()
	shell.add_child(model)
	if boss: model.scale = Vector3.ONE * 1.5
	var tint := Color("c86885") if boss else Color("976baf")
	var body := MeshInstance3D.new()
	var gem := PrismMesh.new()
	gem.size = Vector3(1.05, 1.35, 1.45)
	body.mesh = gem
	body.position.y = 0.92
	body.material_override = BOX._material(tint)
	model.add_child(body)
	for side in [-1, 1]:
		for z in [-0.48, 0.0, 0.48]:
			var leg := ART.box(model, "Leg", Vector3(side * 0.63, 0.45, z), Vector3(0.16, 1.0, 0.17), tint.darkened(0.2))
			leg.rotation.z = side * 0.65
		_illuminate(ART.box(model, "Eye", Vector3(side * 0.2, 0.85, 0.72), Vector3(0.18, 0.12, 0.08), GOLD))
	room.add_child(enemy)
