@tool
extends RefCounted

const ROOT := "res://addons/psx_toolkit/primers/roam_platformer/"
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
const HORROR = preload("res://addons/psx_toolkit/editor/horror_builder.gd")
const ACTION = preload("res://addons/psx_toolkit/editor/action_3d_builder.gd")
const ART = preload("res://addons/psx_toolkit/editor/roam_platformer_art.gd")
const TONE = preload("res://addons/psx_toolkit/editor/synth_tone.gd")
const FIELD = preload(ROOT + "field_object.gd")

static func generate(folder: String, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var profile := PSXRoamProfile.new()
	profile.walk_speed = 5.6
	profile.run_multiplier = 1.5
	profile.jump_speed = 9.4
	profile.gravity = 24.0
	profile.camera_distance = 7.7
	profile.camera_height = 1.15
	profile.shoulder_fov = 66
	profile.pitch_limit_degrees = 62
	profile.jump_sound = TONE.create(230,520,0.12,0.01)
	profile.chime_sound = TONE.create(920,1310,0.22,0.0)
	profile.entry_scene = folder + "/isle.tscn"
	var items := {}
	for row in [["trail_guide","Trail guide","key",0],["wind_bell","Wind bell","key",0],["sun_seed","Sun seed","coin",2],["meadow_sprite","Meadow sprite","spark",0]]:
		var item := PSXItem.new()
		item.id = row[0]
		item.display_name = row[1]
		item.category = row[3]
		var icon: String = row[2]
		item.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/" + icon + ".svg")
		var path := folder + "/" + str(item.id) + ".tres"
		error |= ResourceSaver.save(item, path)
		items[item.id] = load(path)
	profile.stack_limits = {"wind_bell":99,"sun_seed":9999,"meadow_sprite":99}
	profile.starting_items.assign([items.trail_guide])
	profile.starting_quantities.assign([1])
	profile.controls = _controls()
	profile.inventory_layout = PSXInventoryLayout.create(PSXInventoryLayout.Preset.GRID)
	profile.inventory_layout.title = "TRAIL SATCHEL"
	profile.inventory_layout.sections[3].counter_item = &"sun_seed"
	profile.inventory_layout.sections[3].title = "SUN SEEDS"
	profile.transition = PSXTransition.new()
	profile.save_profile = PSXSaveProfile.new()
	profile.save_profile.game_id = "roam_" + folder.sha256_text().left(12)
	profile.save_profile.currency_id = &"sun_seed"
	profile.save_profile.currency_title = "Sun seeds"
	profile.save_profile.menu_title = "TRAIL LANTERN"
	for field in ["controls","inventory_layout","transition","save_profile"]:
		var path := folder + "/%s.tres" % field
		error |= ResourceSaver.save(profile.get(field), path)
		profile.set(field, load(path))
	error |= ResourceSaver.save(profile,folder+"/roam_profile.tres")
	if error != OK: return {"error": error}
	profile = load(folder+"/roam_profile.tres")
	error |= SAVE._save(ART.squirrel(),folder+"/explorer.tscn")
	var actor := ACTION._player(profile, folder, preload(ROOT + "player.gd").new())
	error |= SAVE._save(actor, folder+"/player.tscn")
	if error != OK: return {"error": error}
	var room := preload(ROOT + "room.gd").new()
	room.name = "BellwindIsle"
	room.title = "BELLWIND ISLE"
	room.horror_profile = profile
	_environment(room)
	var terrain := ART.group(room,"Terrain",Vector3.ZERO)
	ART.island(terrain,"Meadow",Vector3.ZERO,18,18)
	for tree in [Vector3(-5,0,-5), Vector3(5.4,0,-4.4), Vector3(-5,0,4.7)]:
		ART.pine(terrain,tree,3.6)
	var camera := Camera3D.new()
	camera.name = "OrbitCamera"
	camera.near = 0.08
	camera.set_meta("psx_id","room_camera")
	room.add_child(camera)
	var rig := PSXAction3DCamera.new()
	rig.name = "Cameras"
	rig.shoulder = camera
	rig.fallback = camera
	room.add_child(rig)
	var player: Node3D = load(folder+"/player.tscn").instantiate()
	player.position = Vector3(0,0.04,5.4)
	room.add_child(player)
	var entry := Marker3D.new()
	entry.name = "Entry"
	entry.set_meta("psx_id","entry")
	entry.position = player.position
	room.add_child(entry)
	var lantern := HORROR._marker(room,"Lantern","Save trail progress",Vector3(2.5,0,5.2),PSXHorrorInteraction.Kind.SAVE,ART.GOLD)
	lantern.chapter = "Bellwind Isle"
	lantern.show_world_label = false
	_course(ART.group(room,"Course",Vector3.ZERO), items)
	error |= SAVE._save(room,profile.entry_scene)
	return {"error":error,"entry":profile.entry_scene}

static func _controls() -> PSXSideControls:
	var controls := preload("res://addons/psx_toolkit/primers/survival_horror/controls.gd").create()
	controls.bindings.assign(controls.bindings.filter(func(b): return b.action not in [&"sh_aim", &"sh_fire"]))
	for binding in controls.bindings:
		match binding.action:
			&"sh_interact": binding.button = JOY_BUTTON_B
			&"sh_item": binding.button = JOY_BUTTON_LEFT_SHOULDER
			&"sh_view":
				binding.title = "Recenter camera"
				binding.button = JOY_BUTTON_RIGHT_SHOULDER
	for row in [["sh_jump","Jump / glide",KEY_SPACE,JOY_BUTTON_A],["bw_spin","Spin",KEY_J,JOY_BUTTON_X],["bw_net","Capture net",KEY_F,JOY_BUTTON_Y],["sh_pause","Pause",KEY_ESCAPE,JOY_BUTTON_START]]:
		var binding := PSXAdventureBinding.new()
		binding.action = row[0]
		binding.title = row[1]
		binding.key = row[2]
		binding.button = row[3]
		controls.bindings.append(binding)
	return controls

static func _environment(room: Node3D) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("448eb9")
	sky.sky_horizon_color = Color("c1e7df")
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("759cba")
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e0e3db")
	env.ambient_light_energy = 0.50
	world.environment = env
	room.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-57,-28,0)
	sun.light_color = Color("fff3d9")
	sun.light_energy = 0.86
	sun.shadow_enabled = true
	room.add_child(sun)
	var horizon := ART.group(room,"Horizon",Vector3.ZERO)
	for i in 18:
		var angle := i * TAU / 18
		var location := Vector3(sin(angle)*59, -8.5 + sin(i*1.7)*1.7, cos(angle)*57)
		ART.oval(horizon,location,Vector3(19,4.5,11),Color("e8f4ec"))
		if i % 2 == 0:
			ART.drum(horizon,location+Vector3.UP*2,4,1.5,8.0+i%3,Color("93b4ad"),7)

static func _course(course: Node3D, items: Dictionary) -> void:
	ART.mill(course,Vector3(0,0,-4.8))
	var mill := preload(ROOT + "mill.gd").new()
	mill.name = "MillBell"
	mill.position = Vector3(0,0,-2.55)
	mill.kind = PSXHorrorInteraction.Kind.PUZZLE
	mill.caption = "Ring the wind bells"
	mill.completion_flag = &"bellwind:mill_awake"
	mill.success_text = "The mill is awake!"
	course.add_child(mill)
	for row in [["WestStep",Vector3(-9.8,1.1,1.7),4.5,4.5],["WestShelf",Vector3(-13.2,2.55,-0.9),4.7,4.5],["HighBluff",Vector3(-16.5,4.0,-4.4),6.4,6.0],["GlideGarden",Vector3(-10,0.9,-14.5),6.6,6.0],["FerryLanding",Vector3(20,0.9,0),7.2,8.0]]:
		ART.island(course,row[0],row[1],row[2],row[3])
	ART.pine(course,Vector3(-17.9,4,-4.3),2.7)
	ART.pine(course,Vector3(-11.8,0.9,-14.3),2.2)
	ART.pine(course,Vector3(21.8,0.9,-1.2),3.6)
	var ferry := preload(ROOT + "ferry.gd").new()
	ferry.name = "Ferry"
	ferry.position = Vector3(10,0.22,0)
	course.add_child(ferry)
	ART.BOX._shape(ferry,Vector3(3.25,0.40,3.25),Vector3.DOWN*0.2)
	for i in 6:
		ART.ART.box(ferry,"Plank",Vector3(-1.35 + i*0.54,-0.18,0),Vector3(0.515,0.36,3.25),Color("ab7951") if i%2 else Color("c39865"))
	for z in [-1.4,1.4]:
		ART.ART.box(ferry,"Runner",Vector3(0,-0.50,z),Vector3(3.5,0.26,0.22),ART.BARK)
	_field(course,"BluffBell",Vector3(-16.6,4.8,-4.7),FIELD.Kind.BELL,items.wind_bell)
	_field(course,"GardenBell",Vector3(-10,1.7,-14.5),FIELD.Kind.BELL,items.wind_bell)
	_field(course,"FerryBell",Vector3(20,1.7,0),FIELD.Kind.BELL,items.wind_bell)
	var seeds := [Vector3(-2,0.75,3.1),Vector3(-4.6,0.75,2.5),Vector3(-7,0.75,1.8),Vector3(-9.8,1.85,1.7),Vector3(-13.2,3.3,-0.9),Vector3(4.5,0.75,0),Vector3(7.3,0.75,0),Vector3(-15.4,4.8,-6.2),Vector3(-11.2,1.65,-13.1)]
	for i in seeds.size(): _field(course,"Seed%d"%i,seeds[i],FIELD.Kind.SEED,items.sun_seed)
	var cache := _field(course,"SeedCrate",Vector3(-2.7,0,3.9),FIELD.Kind.CACHE,items.sun_seed)
	cache.quantity = 4
	var sprite := _field(course,"MeadowSprite",Vector3(3.8,0,2.8),FIELD.Kind.SPRITE,items.meadow_sprite)
	sprite.patrol = PackedVector3Array([Vector3(1.1,0,-3.8),Vector3(-1.7,0,-3.2),Vector3(-2.0,0,0.4),Vector3.ZERO])
	for row in [["WestTrail","Bluff trail  /  Jump the terraces, then glide to the garden.",Vector3(-5.6,0,1.4)],["EastTrail","Ferry trail  /  Ride the timber raft to the far bell.",Vector3(6,0,1.9)]]:
		var sign := HORROR._marker(course,row[0],"Read trail sign",row[2],PSXHorrorInteraction.Kind.NOTE,ART.BARK)
		sign.text = row[1]
		sign.show_world_label = false
	# Bands of daisies mark safe ground at the three landings.
	for pos in [Vector3(-15.5,4,-3.2),Vector3(-9,0.9,-14),Vector3(19,0.9,0.9),Vector3(4,0,3.5),Vector3(-3,0,-2)]:
		for i in 5:
			var at: Vector3 = pos + Vector3(cos(i*2.2)*0.7,0.20,sin(i*2.2)*0.7)
			ART.drum(course,at,0.035,0.03,0.4,ART.JADE,4)
			ART.oval(course,at+Vector3.UP*0.22,Vector3(0.24,0.13,0.24),ART.CREAM)

static func _field(root: Node3D, id: String, at: Vector3, kind: FIELD.Kind, item: PSXItem) -> Node3D:
	var object := FIELD.new()
	object.name = id
	object.kind = kind
	object.item = item
	object.collected_flag = StringName("bellwind:" + id)
	object.position = at
	root.add_child(object)
	ART.field_model(ART.group(object,"Model",Vector3.ZERO),kind)
	return object
