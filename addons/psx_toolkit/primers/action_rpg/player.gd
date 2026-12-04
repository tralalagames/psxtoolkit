class_name PSXActionRPGPlayer
extends PSXHorrorPlayer

signal command_changed
enum Command { ARC_BURST, MEND, RELOAD }

var charge: float:
	get: return float(get_node("/root/PSX").game_state.get("field_charge", 50.0))
	set(value): get_node("/root/PSX").game_state["field_charge"] = clampf(value, 0, 100)
var entry_charge: float
var entry_rounds: int
var choosing := false
var selected_command := Command.ARC_BURST
var target: PSXHorrorEnemy
var highlight: MeshInstance3D
var stride := 0.0
var rules: PSXActionRPGProfile:
	get: return profile as PSXActionRPGProfile

func _ready() -> void:
	super._ready()
	entry_charge = charge
	entry_rounds = combat.rounds
	highlight = ring(0.65, Color("ffe9a4"))
	add_child(highlight)
	highlight.top_level = true
	highlight.hide()
	combat.fired.connect(_on_shot)

func retry_encounter() -> void:
	charge = entry_charge
	if combat.capacity() > 0: combat.rounds = entry_rounds
	get_tree().reload_current_scene()

func save_block_reason() -> String:
	if combat.reload_left > 0: return "Finish reloading first."
	return super.save_block_reason()

func _die() -> void:
	combat.reload_left = 0
	if visual.has_method("fall"): visual.fall()
	super._die()

static func ring(radius: float, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.92
	mesh.outer_radius = radius
	mesh.rings = 32
	mesh.ring_segments = 4
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	instance.material_override = material
	return instance

func _physics_process(delta: float) -> void:
	if dead or get_node("/root/PSX").player_locked:
		velocity = Vector3.ZERO
		if visual.has_method("locomotion"): visual.locomotion(Vector3.ZERO, false, false)
		return
	health.tick(delta, {})
	combat.tick(delta, {})
	equipment.tick(delta, {})
	cameras.select_fixed()
	var axis := Input.get_vector("sh_left", "sh_right", "sh_up", "sh_down")
	if not moving or axis.distance_to(last_input) > 0.5:
		movement_basis = cameras.fixed.global_basis
	moving = axis.length_squared() > 0.01
	last_input = axis
	var direction := _direction(axis, movement_basis)
	var running: bool = combat.reload_left <= 0 and Input.is_action_pressed("sh_run")
	var speed := profile.walk_speed * (profile.run_multiplier if running else 1.0)
	velocity = Vector3(direction.x * speed, maxf(-20.0, velocity.y - 24 * delta), direction.z * speed)
	move_and_slide()
	stride += speed * delta * 3.0
	if not visual.has_method("locomotion"):
		visual.position.y = absf(sin(stride)) * 0.075 if moving else 0.0
	target = _nearest_visible()
	highlight.visible = target != null
	if target != null:
		highlight.global_position = target.global_position + Vector3.UP * 0.08
	if get_parent().battle_active() or combat.needs_reload():
		charge = minf(100, charge + 100 * delta / rules.seconds_per_charge)
	if release_required:
		release_required = Input.is_action_pressed("sh_fire") or Input.is_action_pressed("sh_interact")
	if moving: facing = direction.normalized()
	var gun := combat.weapon()
	var fire := Input.is_action_pressed("sh_fire") if gun != null and gun.automatic else Input.is_action_just_pressed("sh_fire")
	if not release_required and fire and combat.reload_left <= 0:
		if target != null:
			facing = (target.global_position - global_position).slide(Vector3.UP).normalized()
		combat.fire()
	visual.rotation.y = atan2(facing.x, facing.z)
	if visual.has_method("locomotion"):
		visual.locomotion(visual.global_basis.inverse() * get_real_velocity(), running, gun != null and (get_parent().battle_active() or (fire and not release_required)))
	elif visual.has_method("pose"): visual.pose(stride, moving, fire and not release_required, delta)
	if Input.is_action_just_pressed("sh_item"): equipment.use()

func _nearest_visible() -> PSXHorrorEnemy:
	var closest: PSXHorrorEnemy
	var gun := combat.weapon()
	if gun == null: return null
	var distance := gun.range_metres
	for enemy: PSXHorrorEnemy in get_tree().get_nodes_in_group("sh_enemy"):
		if not enemy.visible or enemy.current <= 0: continue
		var gap := global_position.distance_to(enemy.global_position)
		if gap > distance: continue
		var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.2, enemy.global_position + Vector3.UP * 1.2, 1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		closest = enemy
		distance = gap
	return closest

func _on_shot(hit: Dictionary) -> void:
	if hit.get("collider") is PSXHorrorEnemy:
		charge = minf(100, charge + rules.charge_per_hit)

func open_commands() -> void:
	if dead or combat.reload_left > 0 or get_node("/root/PSX").player_locked or (not get_parent().battle_active() and not combat.needs_reload()): return
	if charge < 100:
		message.emit("Command charging  ·  land shots to fill it faster")
		return
	choosing = true
	selected_command = Command.RELOAD if combat.needs_reload() and (combat.rounds == 0 or not get_parent().battle_active()) else Command.ARC_BURST
	get_node("/root/PSX").player_locked = true
	command_changed.emit()

func close_commands() -> void:
	if not choosing: return
	choosing = false
	get_node("/root/PSX").player_locked = false
	release_required = true
	command_changed.emit()

func execute_command() -> void:
	if not choosing or charge < 100: return
	if selected_command == Command.RELOAD:
		if not combat.needs_reload():
			message.emit("Magazine already full")
			return
		combat.begin_reload()
	elif selected_command == Command.MEND:
		if not health.heal(rules.mend_health):
			message.emit("Health is full")
			return
		message.emit("Mend  ·  health restored")
	else:
		var count := 0
		for enemy: PSXHorrorEnemy in get_tree().get_nodes_in_group("sh_enemy"):
			if enemy.visible and global_position.distance_to(enemy.global_position) <= rules.burst_radius:
				if enemy.receive_hit(rules.burst_damage, self): count += 1
		if count == 0:
			message.emit("No hostiles in range  ·  cancel and move closer")
			return
		var wave := ring(rules.burst_radius, Color("78ffda"))
		add_child(wave)
		wave.top_level = true
		wave.global_position = global_position + Vector3.UP * 0.10
		wave.scale = Vector3.ONE * 0.06
		var tween := wave.create_tween()
		tween.tween_property(wave, "scale", Vector3.ONE, 0.28)
		tween.tween_callback(wave.queue_free)
		message.emit("Arc burst  ·  %d hit" % count)
		if visual.has_method("burst"): visual.burst()
	charge = 0
	close_commands()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or dead: return
	if choosing:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ar_command"):
			close_commands()
		elif event.is_action_pressed("sh_up") or event.is_action_pressed("sh_down"):
			if get_parent().battle_active():
				var step := 1 if event.is_action_pressed("sh_down") else -1
				selected_command = wrapi(selected_command + step, 0, 3 if combat.capacity() > 0 else 2)
			command_changed.emit()
		elif event.is_action_pressed("sh_interact"):
			execute_command()
		else: return
	elif get_node("/root/PSX").player_locked: return
	elif event.is_action_pressed("ar_command"): open_commands()
	elif event.is_action_pressed("sh_interact") and not release_required and combat.reload_left <= 0:
		var marker := nearest()
		if marker != null: marker.activate(self)
	else: return
	get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if choosing: close_commands()
	super._exit_tree()
