@tool
extends RefCounted

const BASE = preload("res://addons/psx_toolkit/editor/session_builder.gd")
const TONE = preload("res://addons/psx_toolkit/editor/synth_tone.gd")
const ART = preload("res://addons/psx_toolkit/editor/vector_shmup_art.gd")
const STAGE = preload("res://addons/psx_toolkit/primers/vector_shmup/stage.gd")

static func generate(folder: String, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var profile := PSXVectorShmupProfile.new()
	profile.maximum_health = 8
	profile.controls = PSXSideControls.new()
	var moves := [
		["left", KEY_A, KEY_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1],
		["right", KEY_D, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1],
		["up", KEY_W, KEY_UP, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1],
		["down", KEY_S, KEY_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1]]
	for move in moves:
		var binding := BASE.binding("vs_" + move[0], move[0].capitalize(), move[1], move[3], move[4], move[5])
		binding.alternate_key = move[2]
		profile.controls.bindings.append(binding)
	profile.controls.bindings.append(BASE.binding("vs_fire", "Cannon", KEY_J, JOY_BUTTON_X, JOY_AXIS_TRIGGER_RIGHT, 1, MOUSE_BUTTON_LEFT))
	profile.controls.bindings.append(BASE.binding("vs_pulse", "Defensive pulse", KEY_K, JOY_BUTTON_Y))
	profile.entry_scene = folder + "/sortie.tscn"
	var error := BASE.configure(profile, folder, "vector_shmup", true)
	if error != OK: return {"error": error}
	error |= BASE.SAVE._save(ART.fighter(), folder + "/kestrel.tscn")
	error |= BASE.SAVE._save(ART.hostile(false), folder + "/hornet.tscn")
	error |= BASE.SAVE._save(ART.battery(), folder + "/battery.tscn")
	error |= BASE.SAVE._save(ART.hostile(true), folder + "/citadel.tscn")
	error |= BASE.SAVE._save(ART.terrain(), folder + "/viaduct.tscn")
	if error != OK: return {"error": error}
	var stage := STAGE.new()
	stage.name = "CopperMeridian"
	stage.profile = load(folder + "/vector_shmup_profile.tres")
	stage.fighter_model = load(folder + "/kestrel.tscn")
	stage.escort_model = load(folder + "/hornet.tscn")
	stage.battery_model = load(folder + "/battery.tscn")
	stage.carrier_model = load(folder + "/citadel.tscn")
	stage.terrain_section = load(folder + "/viaduct.tscn")
	stage.score_item = load(folder + "/score.tres")
	stage.cannon_sound = TONE.create(660, 150, 0.09, 0.08)
	stage.pulse_sound = TONE.create(110, 740, 0.32, 0.04)
	stage.impact_sound = TONE.create(120, 32, 0.22, 0.45)
	for index in 3:
		var leg := PSXFlightLeg.new()
		leg.caption = ["Convoy intercept", "Switchyard", "Canyon pursuit"][index]
		leg.view = index as PSXFlightLeg.View
		leg.formation = (index + 1) as PSXFlightLeg.Formation
		leg.seconds = [17.0, 18.0, 21.0][index]
		leg.waves = [3, 3, 2][index]
		leg.ships_per_wave = [2, 3, 3][index]
		leg.flagship = index == 2
		leg.repair_gate = index == 2
		var path: String = folder + "/" + ["convoy", "switchyard", "pursuit"][index] + ".tres"
		error |= ResourceSaver.save(leg, path)
		stage.legs.append(load(path))
	stage.add_child(load(folder + "/player.tscn").instantiate())
	BASE.entry(stage, true)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 45
	camera.current = true
	camera.set_meta("psx_id", "room_camera")
	stage.add_child(camera)
	var scenery := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("527fa4")
	sky.sky_horizon_color = Color("afd6d0")
	sky.sky_curve = 0.25
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("745a5b")
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dfd6c7")
	env.ambient_light_energy = 0.48
	env.fog_enabled = true
	env.fog_light_color = Color("bf998a")
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.08
	scenery.environment = env
	stage.add_child(scenery)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-53, -27, 0)
	sun.light_energy = 0.9
	sun.light_color = Color("ffddaa")
	stage.add_child(sun)
	var convoy := Node3D.new()
	convoy.name = "Convoy"
	stage.add_child(convoy)
	for i in 5:
		var car := Node3D.new()
		car.position = Vector3(-2.7, -4.8, -i * 6.4)
		convoy.add_child(car)
		ART.box(car, Vector3.ZERO, Vector3(1.65, 0.9, 4.9), ART.INK)
		ART.box(car, Vector3(0, 0.70, 0), Vector3(1.50, 0.62, 3.9), ART.COPPER)
		ART.box(car, Vector3(0, 1.14, -0.35), Vector3(1.12, 0.26, 1.4), ART.IVORY)
		for z in [-1.3, 1.3]: ART.box(car, Vector3(0, 0.7, z), Vector3(1.56, 0.62, 0.17), ART.GOLD)
	error |= BASE.SAVE._save(stage, profile.entry_scene)
	return {"error": error, "entry": profile.entry_scene}
