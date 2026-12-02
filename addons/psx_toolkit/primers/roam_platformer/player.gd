extends PSXAction3DPlayer

var grace := 0.0
var buffered_jump := 0.0
var air_jump := false
var gliding := false
var swing := 0.0
var netting := false
var stride := 0.0
var shadow: MeshInstance3D
var jump_voice: AudioStreamPlayer
var chime: AudioStreamPlayer
var rules: PSXRoamProfile:
	get: return profile as PSXRoamProfile

func _ready() -> void:
	super._ready()
	jump_voice = AudioStreamPlayer.new()
	jump_voice.stream = rules.jump_sound
	jump_voice.volume_db = -13
	add_child(jump_voice)
	chime = AudioStreamPlayer.new()
	chime.stream = rules.chime_sound
	chime.volume_db = -12
	add_child(chime)
	var disk := CylinderMesh.new()
	disk.top_radius = 0.38
	disk.bottom_radius = 0.38
	disk.height = 0.009
	disk.radial_segments = 12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color("30463877")
	shadow = MeshInstance3D.new()
	shadow.mesh = disk
	shadow.material_override = mat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.top_level = true
	add_child(shadow)
	shadow.hide()

func _physics_process(delta: float) -> void:
	if dead or paused or get_node("/root/PSX").player_locked:
		mouse_motion = Vector2.ZERO
		return
	if release_required:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		release_required = Input.is_action_pressed("sh_interact") or Input.is_action_pressed("sh_jump")
	health.tick(delta, {})
	equipment.tick(delta, {})
	var look := Input.get_vector("sh_look_left", "sh_look_right", "sh_look_up", "sh_look_down")
	cameras.look(look * profile.aim_speed * delta + mouse_motion * profile.mouse_sensitivity)
	mouse_motion = Vector2.ZERO
	var axis := Input.get_vector("sh_left", "sh_right", "sh_up", "sh_down")
	var forward := Vector3(sin(cameras.yaw), 0, cos(cameras.yaw))
	var right := forward.cross(Vector3.UP)
	var move := right * axis.x - forward * axis.y
	var speed := profile.walk_speed * (profile.run_multiplier if Input.is_action_pressed("sh_run") else 1.0)
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(move * speed, (44 if is_on_floor() else 25) * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if move.length_squared() > 0.01: facing = move.normalized()
	if is_on_floor():
		grace = rules.ledge_grace_seconds
		air_jump = rules.double_jump
	else: grace = maxf(0, grace - delta)
	buffered_jump = maxf(0, buffered_jump - delta)
	if not release_required and Input.is_action_just_pressed("sh_jump"): buffered_jump = 0.12
	if buffered_jump > 0 and (is_on_floor() or grace > 0 or air_jump):
		var grounded := is_on_floor() or grace > 0
		velocity.y = rules.jump_speed * (1.0 if grounded else 0.9)
		jump_voice.pitch_scale = 1.0 if grounded else 1.28
		if jump_voice.stream != null: jump_voice.play()
		if not grounded: air_jump = false
		buffered_jump = 0
		grace = 0
	else:
		if velocity.y > 0 and Input.is_action_just_released("sh_jump"): velocity.y *= 0.58
		velocity.y = maxf(-32, velocity.y - rules.gravity * delta)
	gliding = rules.glide and not is_on_floor() and velocity.y < 0 and Input.is_action_pressed("sh_jump")
	if gliding: velocity.y = maxf(velocity.y, -rules.glide_fall_speed)
	move_and_slide()
	if is_on_floor(): gliding = false
	if global_position.y < get_parent().fall_height:
		global_position = checkpoint
		after_spawn()
		message.emit("Back at the trail lantern")
		return
	swing = maxf(0, swing - delta)
	if swing == 0:
		if rules.spin_enabled and Input.is_action_just_pressed("bw_spin"): use_tool(false)
		elif rules.capture_enabled and Input.is_action_just_pressed("bw_net"): use_tool(true)
	if Input.is_action_just_pressed("sh_item"): equipment.use()
	animate(delta, horizontal.length())
	update_shadow()
	(cameras as PSXAction3DCamera).track(delta)

func update_shadow() -> void:
	var start := global_position + Vector3.UP * 0.22
	var query := PhysicsRayQueryParameters3D.create(start,start + Vector3.DOWN * 14,1,[get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	shadow.visible = not hit.is_empty()
	if shadow.visible:
		shadow.global_position = hit.position + Vector3.UP * 0.018
		shadow.scale = Vector3.ONE * clampf(1 - global_position.distance_to(hit.position) * 0.07,0.48,1)

func use_tool(net: bool) -> void:
	netting = net
	swing = 0.35
	for target in get_tree().get_nodes_in_group("bw_field_object"):
		var offset: Vector3 = target.global_position - global_position
		if offset.length() > rules.tool_reach or absf(offset.y) > 1.6: continue
		if net and offset.length() > 0.65 and offset.slide(Vector3.UP).normalized().dot(facing) < -0.1: continue
		target.use_tool(self, net)

func animate(delta: float, speed: float) -> void:
	stride += speed * delta * 2.7
	var spin := TAU * (1 - swing / 0.35) if swing > 0 and not netting else 0.0
	visual.rotation.y = atan2(facing.x, facing.z) + spin
	visual.position.y = absf(sin(stride)) * minf(speed / 5, 1) * 0.08 if is_on_floor() else 0.0
	var arms := visual.get_node_or_null("Wings") as Node3D
	if arms != null: arms.scale.x = 1.65 if gliding else 1.0
	var net := visual.get_node_or_null("Net") as Node3D
	if net != null:
		net.visible = netting and swing > 0
		net.rotation.y = lerpf(1.2, -1.2, swing / 0.35)

func after_spawn() -> void:
	super.after_spawn()
	grace = 0
	buffered_jump = 0
	air_jump = false
	gliding = false
	swing = 0
	if cameras != null:
		cameras.pitch = -0.28
		cameras.track(0)

func prepare_save_menu() -> void:
	# Menus lock physics. Keep jump momentum for a midair resume.
	release_required = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func switch_view() -> void:
	super.switch_view()
	cameras.pitch = -0.28

func _exit_tree() -> void:
	if jump_voice != null: jump_voice.stop()
	if chime != null: chime.stop()
	super._exit_tree()
