extends Node
@export var profile: PSXRailShooterProfile
@export var title := "NEON ROUTE"
@export var stage_id := "route"
@export var targets: Array[PSXRailTarget] = []
@export var score_item: PSXItem
@export_file("*.tscn") var next_scene := ""
var hero: PSXSessionPlayer
var started := false
var finished := false
var won := false
var elapsed := 0.0
var score := 0
var combo := 0
var best_combo := 0
var magazine := 6
var reload_left := 0.0
var fire_left := 0.0
var cover := false
var aim := Vector2(213,110)
var ship := Vector2(213,185)
var live: Array[Dictionary] = []
var spawned := {}
var route_position := Vector3.ZERO
var hud: CanvasLayer
var view: Control
var shot_flash := 0.0
func _enter_tree() -> void: get_node("/root/PSX").saves.select_game(profile.save_profile)
func _ready() -> void:
	hero = $Player; magazine = profile.magazine_size
	var layer := CanvasLayer.new(); layer.layer = 5; add_child(layer); view = preload("res://addons/psx_toolkit/primers/rail_shooter/view.gd").new(); view.stage = self; view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); view.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(view)
	hud = preload("res://addons/psx_toolkit/primers/session/hud.gd").new(); hud.name = "HUD"; add_child(hud)
	if get_node("/root/PSX").get_flag(StringName("session:"+stage_id+":clear")):
		finished = true; won = true; var record: Dictionary = get_node("/root/PSX").game_state.get("sessions",{}).get(stage_id,{"score":0,"combo":0}); score = int(record.score); best_combo = int(record.combo); hud.show_result(true)
	update_route()
func begin() -> bool:
	if started or finished or profile.duration <= 0 or profile.magazine_size < 1: return false
	started = true; return true
func can_save() -> bool: return not started or finished
func status_text() -> String:
	return "%s  HP %d/%d  SCORE %d\nAMMO %d/%d  %s" % [title,hero.health.current,hero.health.maximum,score,magazine,profile.magazine_size,"RELOADING" if reload_left > 0 else ("COVER" if cover else "COMBO %d" % combo)]
func hint_text() -> String: return "Mouse/R-stick: aim  LMB/RT: fire  R/X: reload  RMB/LT: cover" if profile.mode == 0 else "WASD/L-stick: dodge  Mouse/R-stick: aim  LMB/RT: fire  R/X: reload"
func _process(delta: float) -> void:
	if not started or finished or get_node("/root/PSX").player_locked: return
	elapsed += delta; fire_left = maxf(0,fire_left-delta); shot_flash = maxf(0,shot_flash-delta)
	if reload_left > 0:
		reload_left = maxf(0,reload_left-delta)
		if reload_left == 0: magazine = profile.magazine_size
	cover = profile.mode == 0 and Input.is_action_pressed("rs_cover")
	aim = (aim + Input.get_vector("rs_aim_left","rs_aim_right","rs_aim_up","rs_aim_down")*profile.aim_speed*delta).clamp(Vector2(5,25),Vector2(421,214))
	if profile.mode == 1: ship = (ship+Input.get_vector("rs_left","rs_right","rs_up","rs_down")*profile.flight_speed*delta).clamp(Vector2(30,80),Vector2(396,207))
	update_route()
	for i in targets.size():
		if elapsed >= targets[i].at_seconds and not spawned.has(i): spawned[i] = true; spawn_target(targets[i],i)
	for target in live:
		if target.hp <= 0: continue
		if elapsed-target.born > target.definition.lifetime and not target.definition.boss: remove_target(target); continue
		if not target.definition.civilian and elapsed >= target.attack_at:
			if profile.mode == 0:
				if not cover: hero.receive_hit(1)
			elif ship.distance_to(target.danger) < profile.dodge_radius: hero.receive_hit(1)
			target.danger = ship; target.attack_at += target.definition.attack_interval
	if Input.is_action_pressed("rs_fire"): fire()
	if Input.is_action_just_pressed("rs_reload"): reload()
	if elapsed >= profile.duration and not live.any(func(t): return t.hp > 0 and t.definition.boss): finish(true)
	view.queue_redraw()
func update_route() -> void:
	var ratio := clampf(elapsed/profile.duration,0,1)
	if is_class("Node3D"):
		var path: Path3D = $CameraPath; var camera: Camera3D = $Camera3D
		var point := path.curve.sample_baked(path.curve.get_baked_length()*ratio); var ahead := path.curve.sample_baked(minf(path.curve.get_baked_length(),path.curve.get_baked_length()*ratio+0.5))
		camera.position = point
		if point.distance_to(ahead) > 0.01: camera.look_at_from_position(point,ahead)
		route_position = point
		var craft := get_node_or_null("FlightCraft") as Node3D
		if craft != null:
			craft.visible = profile.mode == 1; craft.global_position = camera.project_position(ship,2.2); craft.global_basis = camera.global_basis
	else:
		var path: Path2D = $CameraPath; var point := path.curve.sample_baked(path.curve.get_baked_length()*ratio); route_position = Vector3(point.x,point.y,0)
func spawn_target(definition: PSXRailTarget, id: int) -> void:
	var record := {"definition":definition,"id":id,"hp":definition.hit_points,"born":elapsed,"attack_at":elapsed+definition.attack_delay,"danger":ship,"screen":Vector2(definition.location.x*426,definition.location.y*240),"origin":route_position,"node":null}
	if is_class("Node3D"):
		var camera: Camera3D = $Camera3D; var body := Area3D.new(); body.collision_layer = 4; body.collision_mask = 0; body.set_meta("rail_target",id)
		var shape := CollisionShape3D.new(); shape.shape = SphereShape3D.new(); shape.shape.radius = 0.8 if definition.boss else 0.5; body.add_child(shape)
		var mesh: Node3D
		if definition.model != null: mesh = definition.model.instantiate()
		else:
			mesh = MeshInstance3D.new(); mesh.mesh = SphereMesh.new(); mesh.mesh.radius = shape.shape.radius; mesh.mesh.height = shape.shape.radius*2; var material := StandardMaterial3D.new(); material.albedo_color = Color("79c2ae") if definition.civilian else (Color("d5a66d") if definition.boss else Color("b56a82")); mesh.material_override = material
		body.add_child(mesh); add_child(body); body.global_position = camera.project_position(record.screen,definition.location.z); record.node = body
	live.append(record)
func screen_position(target: Dictionary) -> Vector2:
	if is_class("Node3D"):
		if target.node == null or $Camera3D.is_position_behind(target.node.global_position): return Vector2(-100,-100)
		return $Camera3D.unproject_position(target.node.global_position)
	return target.screen - Vector2(route_position.x-target.origin.x,route_position.y-target.origin.y)*0.15
func fire() -> bool:
	if not started or finished or cover or reload_left > 0 or fire_left > 0 or get_node("/root/PSX").player_locked or magazine <= 0: return false
	magazine -= 1; fire_left = profile.fire_interval; shot_flash = 0.08
	var found := -1
	if is_class("Node3D"):
		var camera: Camera3D = $Camera3D; var query := PhysicsRayQueryParameters3D.create(camera.project_ray_origin(aim),camera.project_ray_origin(aim)+camera.project_ray_normal(aim)*100,1|4); query.collide_with_areas = true
		var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit.collider.has_meta("rail_target"): found = int(hit.collider.get_meta("rail_target"))
	else:
		for target in live:
			if target.hp > 0 and screen_position(target).distance_to(aim) < (26 if target.definition.boss else 17): found = target.id; break
	for target in live:
		if target.id == found and target.hp > 0:
			if target.definition.civilian: score = maxi(0,score-200); combo = 0; hero.receive_hit(1); remove_target(target); return true
			target.hp -= profile.damage
			if target.hp <= 0: combo += 1; best_combo = maxi(best_combo,combo); score += target.definition.score * mini(5,1+combo/5); remove_target(target)
			return true
	combo = 0; return true
func reload() -> bool:
	if not started or finished or reload_left > 0 or magazine >= profile.magazine_size or get_node("/root/PSX").player_locked: return false
	reload_left = profile.reload_seconds; return true
func remove_target(target: Dictionary) -> void:
	target.hp = 0
	if is_instance_valid(target.node): target.node.queue_free(); target.node = null
func finish(success: bool) -> void:
	if finished: return
	finished = true; won = success; cover = false
	if success:
		var psx := get_node("/root/PSX")
		if not psx.game_state.has("sessions"): psx.game_state.sessions = {}
		var previous: Dictionary = psx.game_state.sessions.get(stage_id,{"score":0,"combo":0})
		hero.inventory.grant(score_item,maxi(0,score-int(previous.score)))
		psx.game_state.sessions[stage_id] = {"score":maxi(score,int(previous.score)),"combo":maxi(best_combo,int(previous.combo))}; psx.set_flag(StringName("session:"+stage_id+":clear"),true)
	hud.show_result(success)
func retry() -> void:
	get_node("/root/PSX").player_locked = false
	for target in live: remove_target(target)
	live.clear(); spawned.clear(); started = false; finished = false; won = false; elapsed = 0; score = 0; combo = 0; best_combo = 0; magazine = profile.magazine_size; reload_left = 0; fire_left = 0; cover = false; hero.dead = false; hero.health.current = hero.health.maximum; hero.health.invulnerability = 0; update_route(); hud.show_ready()
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and started and not finished and not get_node("/root/PSX").player_locked: aim = event.position.clamp(Vector2(5,25),Vector2(421,214))

