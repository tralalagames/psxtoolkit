extends PSXAction3DPlayer
## Swappable controller: toolkit health, inventory, equipment and save adapters remain intact.
@export var walk_frame_seconds := 0.14
@export var attack_texture: Texture2D = preload("res://lost_echoes/prototype/art/hero-attack.png")
@export_group("Dash")
@export_range(0.08, 0.8, 0.01) var dash_start_seconds := 0.18
@export_range(0.1, 0.8, 0.01) var dash_stop_seconds := 0.28
@export_range(0.04, 0.2, 0.01) var dash_frame_seconds := 0.08
@export_range(0.5, 3.0, 0.05) var dash_speed_multiplier := 1.0
@export var dash_start_texture: Texture2D = preload("res://lost_echoes/prototype/art/hero-dash-start.png")
@export var dash_loop_texture: Texture2D = preload("res://lost_echoes/prototype/art/hero-dash-loop.png")
@export var dash_stop_texture: Texture2D = preload("res://lost_echoes/prototype/art/hero-dash-stop.png")
@export_group("Jump")
@export_range(0.04, 0.4, 0.01) var jump_start_seconds := 0.12
@export_range(0.03, 0.15, 0.01) var jump_up_frame_seconds := 0.05
@export_range(0.03, 0.15, 0.01) var jump_down_frame_seconds := 0.06
@export_range(0.08, 0.5, 0.01) var jump_land_seconds := 0.16
@export var jump_start_texture: Texture2D = preload("res://lost_echoes/prototype/art/hero-jump-start.png")
@export var jump_up_texture: Texture2D = preload("res://lost_echoes/prototype/art/hero-jump-up.png")
@export var jump_down_texture: Texture2D = preload("res://lost_echoes/prototype/art/hero-jump-down.png")
@export var jump_land_texture: Texture2D = preload("res://lost_echoes/prototype/art/hero-jump-land.png")
const DASH = preload("res://lost_echoes/prototype/scripts/dash.gd")
var dash := DASH.new()
const JUMP = preload("res://lost_echoes/prototype/scripts/jump.gd")
var jump := JUMP.new()
var walk_clock := 0.0
var sprite: Sprite3D
var walk_texture: Texture2D
var primary_was_down := false
var jump_was_down := false
var ground_shadow: MeshInstance3D
func _ready() -> void:
	super._ready()
	sprite = $Visual/Sprite
	walk_texture = sprite.texture
	for child in get_children():
		if child is MeshInstance3D and child.mesh is CylinderMesh:
			ground_shadow = child
			ground_shadow.top_level = true
			break
	facing = Vector3.FORWARD
	_update_sprite(0.0)
func _physics_process(delta: float) -> void:
	# Sample one rising edge per physics step, even if several inputs arrive together.
	var primary_down := Input.is_action_pressed("sh_fire")
	var primary_pressed := primary_down and not primary_was_down
	primary_was_down = primary_down
	var jump_down := Input.is_action_pressed("sh_jump")
	var jump_pressed := jump_down and not jump_was_down
	jump_was_down = jump_down
	if dead or paused or get_node("/root/PSX").player_locked:
		velocity = Vector3.ZERO
		if not paused: cancel_dash()
		return
	if release_required:
		if Input.is_action_pressed("sh_fire") or Input.is_action_pressed("sh_interact"): return
		release_required = false
	health.tick(delta, {}); equipment.tick(delta, {}); combat.tick(delta, {})
	if jump.is_active():
		_advance_jump(delta)
		return
	if combat.is_attacking():
		velocity = Vector3.ZERO; moving = false
		_update_sprite(0.0)
		return
	var input := Input.get_vector("sh_left", "sh_right", "sh_up", "sh_down")
	var camera := get_viewport().get_camera_3d()
	var right := camera.global_basis.x; right.y = 0.0
	var back := camera.global_basis.z; back.y = 0.0
	var direction := (right.normalized() * input.x + back.normalized() * input.y).limit_length()
	var desired_facing := cardinal_direction(direction) if direction.length_squared() > 0.01 else facing
	if direction.length_squared() > 0.01 and not dash.is_committed(): facing = desired_facing
	# Resolve attack before movement/jump so the very first wind-up frame is planted.
	if primary_pressed and not dash.is_committed():
		var target := nearest()
		if target != null:
			cancel_dash(); target.activate(self); velocity = Vector3.ZERO; moving = false
			_update_sprite(0.0)
			return
		elif combat.fire():
			_update_sprite(0.0)
			return
	if jump_pressed and is_on_floor():
		var takeoff_momentum := dash.direction * dash.current_speed if dash.is_committed() else direction * profile.walk_speed
		var takeoff_facing := dash.facing if dash.is_committed() else facing
		cancel_dash()
		jump.start_seconds = maxf(0.04, jump_start_seconds); jump.up_frame_seconds = maxf(0.03, jump_up_frame_seconds)
		jump.down_frame_seconds = maxf(0.03, jump_down_frame_seconds); jump.land_seconds = maxf(0.08, jump_land_seconds)
		jump.begin(takeoff_momentum, takeoff_facing, (profile as PSXAction3DProfile).jump_speed)
		_advance_jump(0.0)
		return
	dash.start_seconds = maxf(0.08, dash_start_seconds); dash.stop_seconds = maxf(0.1, dash_stop_seconds)
	dash.loop_frame_seconds = maxf(0.04, dash_frame_seconds)
	var dash_velocity := dash.tick(delta, direction, Input.is_action_pressed("sh_run"), is_on_floor(), profile.walk_speed * profile.run_multiplier * dash_speed_multiplier, desired_facing)
	var horizontal := dash_velocity if dash.state != DASH.State.NONE else direction * profile.walk_speed
	if dash.state != DASH.State.NONE: facing = dash.facing
	velocity.x = horizontal.x; velocity.z = horizontal.z
	velocity.y = maxf(-22.0, velocity.y - (profile as PSXAction3DProfile).gravity * delta)
	var was_grounded := is_on_floor()
	move_and_slide()
	if was_grounded and not is_on_floor() and velocity.y < -0.01:
		jump.begin_fall(Vector3(velocity.x, 0, velocity.z), facing, velocity.y)
		cancel_dash()
	if dash.state == DASH.State.DASH and is_on_wall() and Vector3(velocity.x, 0, velocity.z).dot(dash.direction) < dash.current_speed * 0.2: dash.hit_wall()
	moving = horizontal.length_squared() > 0.01
	_update_sprite(delta)
	if Input.is_action_just_pressed("sh_item"): equipment.use()
	if Input.is_action_just_pressed("le_echo"): equipment.use_ability()
	if Input.is_action_just_pressed("le_previous"): inventory.cycle_ability(-1)
	if Input.is_action_just_pressed("le_next"): inventory.cycle_ability(1)
	if global_position.y < -8.0: global_position = checkpoint
func _advance_jump(delta: float) -> void:
	velocity = jump.tick(delta, (profile as PSXAction3DProfile).gravity)
	facing = jump.facing
	if jump.state in [JUMP.State.START, JUMP.State.LAND]: velocity.y = -0.5
	move_and_slide()
	jump.after_move(is_on_floor(), is_on_ceiling(), is_on_wall(), velocity)
	moving = Vector2(velocity.x, velocity.z).length_squared() > 0.01
	_update_sprite(delta)
	if global_position.y < -8.0:
		jump.cancel(); global_position = checkpoint; velocity = Vector3.ZERO
func cardinal_direction(direction: Vector3) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var right := camera.global_basis.x; right.y = 0; right = right.normalized()
	var back := camera.global_basis.z; back.y = 0; back = back.normalized()
	var projected := Vector2(direction.dot(right), direction.dot(back))
	# Keep the previous axis on a diagonal tie, avoiding flicker with a controller.
	if absf(absf(projected.x) - absf(projected.y)) < 0.08 and absf(facing.dot(right)) > 0.9:
		return right * (1.0 if projected.x >= 0 else -1.0)
	if absf(projected.x) > absf(projected.y): return right * (1.0 if projected.x > 0 else -1.0)
	return back * (1.0 if projected.y > 0 else -1.0)
func _update_sprite(delta: float) -> void:
	if sprite == null: return
	_update_ground_shadow()
	visual.rotation = Vector3.ZERO
	var camera := get_viewport().get_camera_3d()
	var right := camera.global_basis.x; right.y = 0
	var back := camera.global_basis.z; back.y = 0
	var projected := Vector2(facing.dot(right.normalized()), facing.dot(back.normalized()))
	var row := 0
	if absf(projected.x) > absf(projected.y): row = 1 if projected.x > 0 else 3
	else: row = 2 if projected.y > 0 else 0
	var attacking: bool = combat.is_attacking()
	var texture := attack_texture if attacking else walk_texture
	if not attacking:
		match dash.state:
			DASH.State.START: texture = dash_start_texture
			DASH.State.DASH: texture = dash_loop_texture
			DASH.State.STOP: texture = dash_stop_texture
		match jump.state:
			JUMP.State.START: texture = jump_start_texture
			JUMP.State.UP: texture = jump_up_texture
			JUMP.State.DOWN: texture = jump_down_texture
			JUMP.State.LAND: texture = jump_land_texture
	if sprite.texture != texture: sprite.texture = texture
	walk_clock += delta if moving and not attacking else 0.0
	var frame_index: int = combat.animation_frame() if attacking else (int(walk_clock / walk_frame_seconds) % 4 if moving else 0)
	if not attacking and dash.state != DASH.State.NONE: frame_index = dash.animation_frame()
	if not attacking and jump.is_active(): frame_index = jump.animation_frame()
	sprite.frame = row * 4 + frame_index
	sprite.modulate = Color(1.0, 0.65, 0.55) if health.invulnerability > 0 and fmod(health.invulnerability, 0.16) > 0.08 else Color.WHITE
func _update_ground_shadow() -> void:
	if ground_shadow == null: return
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3, global_position + Vector3.DOWN * 20.0, collision_mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	ground_shadow.visible = not hit.is_empty()
	if hit.is_empty(): return
	ground_shadow.global_position = hit.position + Vector3.UP * 0.015
	var size := clampf(1.0 - maxf(0.0, global_position.y - hit.position.y) * 0.18, 0.55, 1.0)
	ground_shadow.scale = Vector3(size, 1.0, size)
func _input(_event: InputEvent) -> void: pass
func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo(): return
	if event.is_action_pressed("le_photo"):
		get_parent().get_node("HUD").toggle_photo(); get_viewport().set_input_as_handled(); return
	if event.is_action_pressed("sh_pause") and not get_node("/root/PSX").player_locked:
		get_parent().get_node("HUD").toggle_pause(); get_viewport().set_input_as_handled(); return
	if paused or dead or combat.is_attacking() or jump.is_active() or get_node("/root/PSX").player_locked: return
	if event.is_action_pressed("sh_interact") and not release_required:
		var target := nearest()
		if target != null: cancel_dash(); target.activate(self)
		get_viewport().set_input_as_handled()
func after_spawn() -> void:
	# Retain the fixed composition after load and inventory close.
	velocity = Vector3.ZERO; aiming = false; release_required = true
	cancel_dash()
	jump.cancel()
	if combat != null: combat.cancel_action()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if cameras != null: cameras.snap()
	if sprite != null: _update_sprite(0.0)
func switch_view() -> void: pass
func prepare_save_menu() -> void:
	combat.cancel_action()
	cancel_dash()
	velocity = Vector3.ZERO; moving = false; release_required = true
	_update_sprite(0.0)
func _die() -> void:
	combat.cancel_action()
	cancel_dash()
	jump.cancel()
	super._die()
func cancel_dash() -> void:
	dash.cancel()
	velocity.x = 0.0; velocity.z = 0.0

