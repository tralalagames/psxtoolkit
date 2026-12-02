@tool
extends RefCounted
const BASE = preload("res://addons/psx_toolkit/editor/session_builder.gd")
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
const BOX = preload("res://addons/psx_toolkit/editor/rail_builder.gd")
static func generate(folder: String, use_3d := false, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and not overwrite: return {"error":ERR_ALREADY_EXISTS}
	var profile := PSXRailShooterProfile.new(); profile.controls = PSXSideControls.new(); profile.maximum_health = 8; profile.entry_scene = folder+"/route.tscn"
	for row in [["left",KEY_A,JOY_AXIS_LEFT_X,-1],["right",KEY_D,JOY_AXIS_LEFT_X,1],["up",KEY_W,JOY_AXIS_LEFT_Y,-1],["down",KEY_S,JOY_AXIS_LEFT_Y,1],["aim_left",KEY_LEFT,JOY_AXIS_RIGHT_X,-1],["aim_right",KEY_RIGHT,JOY_AXIS_RIGHT_X,1],["aim_up",KEY_UP,JOY_AXIS_RIGHT_Y,-1],["aim_down",KEY_DOWN,JOY_AXIS_RIGHT_Y,1]]: profile.controls.bindings.append(BASE.binding("rs_"+row[0],str(row[0]).capitalize(),row[1],JOY_BUTTON_INVALID,row[2],row[3]))
	profile.controls.bindings.append(BASE.binding("rs_fire","Fire",KEY_J,JOY_BUTTON_INVALID,JOY_AXIS_TRIGGER_RIGHT,1,MOUSE_BUTTON_LEFT))
	profile.controls.bindings.append(BASE.binding("rs_cover","Cover",KEY_Q,JOY_BUTTON_INVALID,JOY_AXIS_TRIGGER_LEFT,1,MOUSE_BUTTON_RIGHT))
	profile.controls.bindings.append(BASE.binding("rs_reload","Reload",KEY_R,JOY_BUTTON_X))
	var error := BASE.configure(profile,folder,"rail_shooter",use_3d); profile = load(folder+"/rail_shooter_profile.tres")
	for second in [false,true]:
		var id := "tower" if second else "route"; var room: Node = Node3D.new() if use_3d else Node2D.new(); room.set_script(load("res://addons/psx_toolkit/primers/rail_shooter/stage.gd")); room.name = id.capitalize(); room.title = "SKY TOWER" if second else "NEON ROUTE"; room.stage_id = id; room.profile = profile; room.score_item = load(folder+"/score.tres"); room.next_scene = "" if second else folder+"/tower.tscn"
		var definitions: Array[PSXRailTarget] = []
		for i in 9:
			var target := PSXRailTarget.new(); target.at_seconds = 2+i*3; target.location = Vector3(0.25+(i%3)*0.25,0.38+(i%2)*0.15,12); target.hit_points = 12 if i == 8 else 2; target.boss = i == 8; target.civilian = i == 3 or i == 6; target.score = 1500 if target.boss else 100; target.attack_delay = 2.5 if second else 3.5; target.lifetime = 7
			var file := folder+"/%s_target_%d.tres" % [id,i]; error |= ResourceSaver.save(target,file); definitions.append(load(file))
		room.targets = definitions
		room.add_child(load(folder+"/player.tscn").instantiate()); BASE.entry(room,use_3d)
		if use_3d:
			var path := Path3D.new(); path.name = "CameraPath"; path.curve = Curve3D.new(); path.curve.add_point(Vector3(0,2,10)); path.curve.add_point(Vector3(0,2,-5)); path.curve.add_point(Vector3(4,3,-20)); room.add_child(path)
			var camera := Camera3D.new(); camera.name = "Camera3D"; camera.fov = 65; camera.near = 0.1; camera.set_meta("psx_id","room_camera"); room.add_child(camera)
			var craft := Node3D.new(); craft.name = "FlightCraft"; room.add_child(craft); ART.box(craft,"Hull",Vector3.ZERO,Vector3(0.14,0.1,0.35),Color("8acfe0")); ART.box(craft,"Wings",Vector3(0,0,0.08),Vector3(0.5,0.04,0.1),Color("d5b47c"))
			var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("18263a"); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.7; room.add_child(env)
			var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-65,-25,0); room.add_child(light)
			BOX._box(room,"Ground",Vector3(0,-0.5,-12),Vector3(34,1,70),Color("4b5969"))
			for z in range(-40,16,6):
				for x in [-14,14]: BOX._box(room,"Building",Vector3(x,3,z),Vector3(3,6,3),Color("687281"))
		else:
			var path := Path2D.new(); path.name = "CameraPath"; path.curve = Curve2D.new(); path.curve.add_point(Vector2.ZERO); path.curve.add_point(Vector2(600,0)); path.curve.add_point(Vector2(1200,-120)); room.add_child(path)
			var camera := Camera2D.new(); camera.name = "Camera2D"; camera.position = Vector2(213,120); camera.set_meta("psx_id","room_camera"); room.add_child(camera)
		error |= BASE.SAVE._save(room,folder+"/"+id+".tscn")
	return {"error":error,"entry":profile.entry_scene}
