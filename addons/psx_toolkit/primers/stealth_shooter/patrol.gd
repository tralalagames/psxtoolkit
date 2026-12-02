extends "res://addons/psx_toolkit/primers/action_3d/enemy.gd"

signal detected

@export var route := PackedVector3Array([Vector3.ZERO, Vector3(4, 0, 0)])
@export_range(10, 160) var scan_angle := 68.0
@export_range(0.1, 8.0) var detection_seconds := 1.35
@export var hearing_range := 10.0
@export var alarm_flag: StringName = &"night:alarm"
var suspicion := 0.0
var engaged := false
var waypoint := 1
var listening := 0.0
var fan := ImmediateMesh.new()
var light_material := StandardMaterial3D.new()
var fan_material := StandardMaterial3D.new()
var redraw_in := 0.0

func _ready() -> void:
	super._ready()
	add_to_group("signal_patrol")
	light_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	$Optic.material_override = light_material
	var footprint := MeshInstance3D.new()
	footprint.mesh = fan
	footprint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(footprint)
	fan_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fan_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fan_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var actor := get_tree().get_first_node_in_group("psx_player")
	if actor != null: actor.combat.fired.connect(func(_hit): hear(actor.global_position))

func hear(at: Vector3) -> void:
	var offset := at - global_position
	if current <= 0 or engaged or offset.length() > hearing_range: return
	listening = 1.5
	suspicion = maxf(suspicion, 0.28)
	rotation.y = atan2(offset.x, offset.z)

func sees(actor: Node3D) -> bool:
	var offset := actor.global_position - global_position
	offset.y = 0
	if offset.length() > detection_radius: return false
	if offset.length() > 0.1 and global_basis.z.dot(offset.normalized()) < cos(deg_to_rad(scan_angle * 0.5)): return false
	var eye := global_position + Vector3.UP * 1.25
	var chest := actor.global_position + Vector3.UP * (0.64 if actor.crouched else 1.35)
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, chest, 1)).is_empty()

func _physics_process(delta: float) -> void:
	var psx := get_node("/root/PSX")
	var actor := get_tree().get_first_node_in_group("psx_player")
	if current <= 0 or psx.player_locked or actor == null or actor.dead: return
	var seen := sees(actor)
	if seen:
		var offset: Vector3 = actor.global_position - global_position
		if engaged: rotation.y = atan2(offset.x, offset.z)
		suspicion = minf(1, suspicion + delta / (detection_seconds * (2.2 if actor.crouched else 1.0)))
		if suspicion >= 1 and not engaged:
			engaged = true
			if alarm_flag != &"": psx.set_flag(alarm_flag, true)
			detected.emit()
		if engaged: super._physics_process(delta)
	else:
		listening = maxf(0, listening - delta)
		suspicion = maxf(0, suspicion - delta * (0.32 if engaged else 0.5))
		if suspicion <= 0:
			engaged = false
			if listening <= 0: _walk_route(delta)
	var tint := Color("ff5851") if engaged else (Color("ffd065") if suspicion > 0 else Color("58d8cd"))
	light_material.albedo_color = tint
	fan_material.albedo_color = Color(tint, 0.22)
	redraw_in -= delta
	if redraw_in <= 0:
		redraw_in = 0.1
		_draw_scan()

func _walk_route(delta: float) -> void:
	if route.is_empty(): return
	waypoint %= route.size()
	var offset := home + route[waypoint] - position
	offset.y = 0
	if offset.length() < 0.12:
		waypoint = (waypoint + 1) % route.size()
		return
	var heading := atan2(offset.x, offset.z)
	rotation.y = rotate_toward(rotation.y, heading, delta * 2.4)
	velocity = offset.normalized() * minf(speed, offset.length() / delta)
	move_and_slide()

func _draw_scan() -> void:
	fan.clear_surfaces()
	fan.surface_begin(Mesh.PRIMITIVE_TRIANGLES, fan_material)
	var prior := Vector3.ZERO
	var eye := global_position + Vector3.UP * 1.25
	for i in 17:
		var angle := deg_to_rad(scan_angle) * (float(i) / 16 - 0.5)
		var edge := Vector3(sin(angle), 0, cos(angle)) * detection_radius
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + global_basis * edge, 1))
		if not hit.is_empty(): edge = edge.normalized() * eye.distance_to(hit.position)
		edge.y = 0.045
		if i > 0:
			fan.surface_add_vertex(Vector3.UP * 0.045)
			fan.surface_add_vertex(prior)
			fan.surface_add_vertex(edge)
		prior = edge
	fan.surface_end()

func capture_save_state() -> Dictionary:
	var data := super.capture_save_state()
	data.merge({"yaw": rotation.y, "waypoint": waypoint, "suspicion": suspicion, "engaged": engaged, "listening": listening})
	return data

func restore_save_state(data: Dictionary) -> void:
	super.restore_save_state(data)
	rotation.y = data.get("yaw", rotation.y)
	waypoint = int(data.get("waypoint", 1))
	suspicion = clampf(data.get("suspicion", 0.0), 0, 1)
	engaged = data.get("engaged", false)
	listening = data.get("listening", 0.0)
