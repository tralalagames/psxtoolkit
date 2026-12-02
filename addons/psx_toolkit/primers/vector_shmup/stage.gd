extends Node3D

const BATTLE = preload("res://addons/psx_toolkit/primers/vector_shmup/battle.gd")

@export var title := "Copper Meridian"
@export var stage_id := "copper_meridian"
@export var profile: PSXVectorShmupProfile
@export var legs: Array[PSXFlightLeg] = []
@export var fighter_model: PackedScene
@export var escort_model: PackedScene
@export var battery_model: PackedScene
@export var carrier_model: PackedScene
@export var terrain_section: PackedScene
@export var score_item: PSXItem
@export var cannon_sound: AudioStream
@export var pulse_sound: AudioStream
@export var impact_sound: AudioStream
@export_file("*.tscn") var next_scene := ""

@onready var hero: PSXSessionPlayer = $Player
@onready var camera: Camera3D = $Camera3D
var craft: Node3D
var battle: Node3D
var hud: CanvasLayer
var terrain: Array[Node3D] = []
var train: Array[Node3D] = []
var started := false
var finished := false
var won := false
var score := 0
var leg_index := 0
var leg_time := 0.0
var distance := 0.0
var wave_index := 0
var gate_sent := false
var carrier_sent := false
var carrier_down := false
var old_view := Quaternion.IDENTITY
var flight_rotation := Quaternion.IDENTITY
var cannon: AudioStreamPlayer
var pulse_audio: AudioStreamPlayer
var impact: AudioStreamPlayer
var stick_position := Vector2(-3, -0.7)
var pulse_left := 0.0
var shot_left := 0.0
var chase_target: Node3D
var sight_pixel := Vector2.ZERO
var notice := ""
var notice_left := 0.0
var leg: PSXFlightLeg:
	get: return legs[leg_index]

func _enter_tree() -> void:
	get_node("/root/PSX").saves.select_game(profile.save_profile)

func _ready() -> void:
	# A cleared stage is a playable practice lane for authoring the first leg.
	if legs.is_empty(): legs.append(PSXFlightLeg.new())
	craft = fighter_model.instantiate()
	hero.add_child(craft)
	battle = BATTLE.new()
	add_child(battle)
	cannon = voice(cannon_sound, -12)
	pulse_audio = voice(pulse_sound, -7)
	impact = voice(impact_sound, -8)
	for i in 7:
		var chunk := terrain_section.instantiate() as Node3D
		add_child(chunk)
		terrain.append(chunk)
	for wagon in $Convoy.get_children(): train.append(wagon)
	old_view = orientation(leg.view)
	update_flight(0, Vector2.ZERO)
	hud = preload("res://addons/psx_toolkit/primers/vector_shmup/hud.gd").new()
	hud.name = "HUD"
	add_child(hud)
	var psx := get_node("/root/PSX")
	if psx.get_flag(clear_key()):
		score = int(psx.game_state.get("sessions", {}).get(stage_id, {}).get("score", 0))
		finished = true
		won = true
		hud.show_result(true)

func clear_key() -> StringName:
	return StringName("session:" + stage_id + ":clear")

func voice(stream: AudioStream, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume
	add_child(player)
	return player

static func orientation(view: PSXFlightLeg.View) -> Quaternion:
	match view:
		PSXFlightLeg.View.SIDE: return Basis.looking_at(Vector3.LEFT, Vector3.UP).get_rotation_quaternion()
		PSXFlightLeg.View.OVERHEAD: return Basis.looking_at(Vector3.DOWN, Vector3.FORWARD).get_rotation_quaternion()
	return Quaternion.IDENTITY

func begin() -> bool:
	if started or finished: return false
	started = true
	return true

func can_save() -> bool:
	return not started or finished

func update_flight(delta: float, axis: Vector2) -> void:
	var weight := 1.0 if leg.blend_seconds <= 0 else smoothstep(0, leg.blend_seconds, leg_time)
	flight_rotation = old_view.slerp(orientation(leg.view), weight)
	var frame := Basis(flight_rotation)
	# Raise the broadside shot just enough to read the wings and convoy deck.
	var tilt := -0.17 * absf(frame.z.x)
	camera.basis = frame * Basis(Vector3.RIGHT, tilt)
	camera.position = camera.basis.z * 17.0
	stick_position += Vector2(axis.x, -axis.y) * profile.handling * delta
	stick_position = stick_position.clamp(Vector2(-9.7, -4.65), Vector2(9.7, 4.65))
	hero.position = frame.x * stick_position.x + frame.y * stick_position.y
	craft.rotation.z = lerp_angle(craft.rotation.z, -0.40 * axis.x, minf(1, 7 * delta))
	craft.rotation.x = lerp_angle(craft.rotation.x, -0.20 * axis.y, minf(1, 7 * delta))
	craft.visible = hero.health.invulnerability <= 0 or fmod(hero.health.invulnerability, 0.14) < 0.09
	for i in terrain.size():
		terrain[i].position.z = 40 - i * 40 + fposmod(distance, 40)
	for i in train.size():
		train[i].position.z = fposmod(i * 6.4 + distance * 0.40 + 20, 65) - 35

func aim_point() -> Vector3:
	return Vector3(hero.position.x * 1.7, hero.position.y * 1.7 + 2.8, -18)

func update_chase_sight() -> void:
	chase_target = null
	if leg.view != PSXFlightLeg.View.CHASE or leg_time < leg.blend_seconds: return
	var raw := camera.unproject_position(to_global(aim_point()))
	sight_pixel = raw
	var best_gap := INF
	var best_depth := INF
	for foe: Node3D in battle.contacts:
		var depth: float = hero.position.z - foe.position.z
		if depth <= BATTLE.MUZZLE_OFFSET or not camera.is_position_in_frustum(foe.global_position): continue
		if hero.position.distance_to(foe.position) > BATTLE.CANNON_SPEED * BATTLE.CANNON_LIFETIME: continue
		var center := camera.unproject_position(foe.global_position)
		var edge := camera.unproject_position(foe.global_position + camera.global_basis.x * float(foe.radius))
		var gap := maxf(0, raw.distance_to(center) - center.distance_to(edge))
		# A shield under the cursor blocks the shot, but never attracts near misses.
		if gap > profile.chase_snap_pixels or (not foe.exposed and gap > 0): continue
		if gap > best_gap or (is_equal_approx(gap, best_gap) and depth >= best_depth): continue
		best_gap = gap
		best_depth = depth
		chase_target = foe
		sight_pixel = raw.move_toward(center, profile.chase_snap_pixels)

func chase_shot_direction() -> Vector3:
	if chase_target == null: return hero.position.direction_to(aim_point())
	var intercept := chase_target.position
	# Refine the intercept using the same flight path the contact actually flies.
	for i in 3:
		var travel := maxf(0, hero.position.distance_to(intercept) - BATTLE.MUZZLE_OFFSET) / BATTLE.CANNON_SPEED
		intercept = chase_target.position_at(chase_target.age + travel)
	return hero.position.direction_to(intercept)

func _physics_process(delta: float) -> void:
	if not started or finished or get_node("/root/PSX").player_locked: return
	leg_time += delta
	distance += delta * profile.scroll_speed
	shot_left = maxf(0, shot_left - delta)
	pulse_left = maxf(0, pulse_left - delta)
	notice_left = maxf(0, notice_left - delta)
	var axis := Input.get_vector("vs_left", "vs_right", "vs_up", "vs_down")
	update_flight(delta, axis)
	deploy()
	update_chase_sight()
	if Input.is_action_pressed("vs_fire") and shot_left <= 0:
		var direction := Vector3.FORWARD
		if leg.view == PSXFlightLeg.View.CHASE:
			direction = chase_shot_direction()
		battle.shoot(hero.position + direction * BATTLE.MUZZLE_OFFSET, direction, false)
		cannon.play()
		shot_left = profile.shot_interval
	if Input.is_action_just_pressed("vs_pulse") and pulse_left <= 0:
		battle.pulse(hero.position)
		pulse_audio.play()
		pulse_left = profile.pulse_recharge
	battle.advance(delta, hero.position)
	battle.effects(delta)
	if finished: return
	if leg_time >= leg.seconds and (not leg.flagship or carrier_down):
		if leg_index + 1 == legs.size(): finish(true)
		else: next_leg()

func deploy() -> void:
	var intro := minf(leg.blend_seconds + 0.7, leg.seconds * 0.3)
	var interval := (leg.seconds - intro) * 0.8 / maxi(1, leg.waves)
	if leg.formation != PSXFlightLeg.Formation.NONE:
		while wave_index < leg.waves and leg_time >= intro + wave_index * interval:
			battle.spawn_wave(leg, wave_index)
			wave_index += 1
	if leg.repair_gate and not gate_sent and leg_time >= intro:
		battle.gate()
		gate_sent = true
		report("Fly through the cyan ring to repair")
	if leg.flagship and not carrier_sent and leg_time >= leg.seconds * 0.65:
		battle.spawn_carrier()
		carrier_sent = true
		report("CITADEL   /   Fire on the lit core")

func next_leg() -> void:
	old_view = flight_rotation
	leg_index += 1
	leg_time = 0
	wave_index = 0
	gate_sent = false
	carrier_sent = false
	carrier_down = false
	report(leg.caption)

func report(text: String) -> void:
	notice = text
	notice_left = 2.2

func repair() -> void:
	hero.health.heal(2)
	score += 200
	report("Gate cleared   +200   /   Hull serviced")

func hit() -> void:
	if not finished and hero.receive_hit(1):
		impact.play()
		if not hero.dead: report("Hull hit")

func finish(success: bool) -> void:
	if finished: return
	finished = true
	won = success
	if success:
		var psx := get_node("/root/PSX")
		if not psx.game_state.has("sessions"): psx.game_state.sessions = {}
		var records: Dictionary = psx.game_state.sessions
		var previous := int(records.get(stage_id, {}).get("score", 0))
		if score > previous: hero.inventory.grant(score_item, score - previous)
		records[stage_id] = {"score": maxi(score, previous), "combo": 0}
		psx.set_flag(clear_key(), true)
	hud.show_result(success)

func retry() -> void:
	get_node("/root/PSX").player_locked = false
	battle.reset()
	chase_target = null
	hero.dead = false
	hero.health.current = hero.health.maximum
	hero.health.invulnerability = 0
	leg_index = 0
	leg_time = 0
	distance = 0
	wave_index = 0
	gate_sent = false
	carrier_sent = false
	carrier_down = false
	started = false
	finished = false
	won = false
	score = 0
	pulse_left = 0
	shot_left = 0
	notice_left = 0
	stick_position = Vector2(-3, -0.7)
	craft.rotation = Vector3.ZERO
	old_view = orientation(leg.view)
	update_flight(0, Vector2.ZERO)
	hud.show_ready()

func status_text() -> String:
	return "%s    /    HULL %d    /    %05d" % [leg.caption.to_upper(), hero.health.current, score]

func hint_text() -> String:
	if notice_left > 0: return notice
	if carrier_sent and not carrier_down:
		for foe in battle.contacts:
			if foe.boss: return "CITADEL    %02d    /    %s" % [foe.hp, "CORE OPEN" if foe.exposed else "SHIELDED   ·   Evade the volley"]
	return "WASD / Stick   Fly      J / X   Fire      K / Y   Pulse %s" % ("ready" if pulse_left <= 0 else "%.1fs" % pulse_left)
