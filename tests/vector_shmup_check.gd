extends SceneTree

const SCENE := "res://examples/vector_shmup/sortie.tscn"
const BUILDER = preload("res://addons/psx_toolkit/editor/game_builder.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	checks += 1
	print("PASS " if condition else "FAIL ", description)
	if not condition: failures += 1

func frames(count: int) -> void:
	for i in count: await physics_frame

func steer(displacement: Vector2) -> void:
	for row in [["vs_left", -displacement.x], ["vs_right", displacement.x], ["vs_up", displacement.y], ["vs_down", -displacement.y]]:
		if row[1] > 0.13: Input.action_press(row[0], minf(1.0, row[1]))
		else: Input.action_release(row[0])

func check_chase_aim(stage: Node) -> void:
	stage.retry()
	stage.hud.start()
	stage.leg_index = 2
	stage.leg_time = 3
	stage.old_view = stage.orientation(PSXFlightLeg.View.CHASE)
	stage.wave_index = stage.leg.waves
	stage.gate_sent = true
	stage.stick_position = Vector2(1, -0.35)
	stage.update_flight(0, Vector2.ZERO)
	var raw: Vector2 = stage.camera.unproject_position(stage.aim_point())
	var wave := PSXFlightLeg.new()
	wave.view = PSXFlightLeg.View.CHASE
	wave.ships_per_wave = 1
	for z: float in [-5.5, -30.0]:
		stage.battle.spawn_wave(wave, 0)
		var foe: Node3D = stage.battle.contacts.back()
		var depth: float = stage.camera.position.z - z
		var center: Vector3 = stage.camera.project_position(raw, depth)
		var edge: Vector2 = stage.camera.unproject_position(center + Vector3.RIGHT * float(foe.radius))
		# Near escort directly under the cursor; far escort three pixels outside its hit area.
		var offset := Vector2.ZERO if z > -10 else Vector2.RIGHT * (raw.distance_to(edge) + 3)
		foe.origin = stage.camera.project_position(raw + offset, depth)
		foe.fly(0)
		var hull: int = foe.hp
		stage.shot_left = 0
		Input.action_press("vs_fire")
		stage._physics_process(1.0 / 60)
		Input.action_release("vs_fire")
		stage.hud._process(0)
		check(stage.chase_target == foe and stage.hud.center_dot.visible and stage.hud.sight.modulate == Color("81ff55"), "Vulnerable escort under or near the cursor shows a green lock at z=%s" % z)
		check(raw.distance_to(stage.sight_pixel) <= stage.profile.chase_snap_pixels + 0.01, "Visual snap stays within the configured margin")
		for tick in 66: stage._physics_process(1.0 / 60)
		check(foe.hp == hull - 1, "One aimed bolt hits a moving escort at z=%s" % z)
		stage.battle.remove_contact(foe)
	stage.battle.spawn_carrier()
	var boss: Node3D = stage.battle.contacts.back()
	stage.stick_position = Vector2(boss.position.x, boss.position.y - 2.8) / 1.7
	stage.update_flight(0, Vector2.ZERO)
	stage.update_chase_sight()
	stage.hud._process(0)
	check(stage.chase_target == boss and stage.hud.sight.modulate == Color("ffba55") and not stage.hud.center_dot.visible, "Shielded carrier shows amber instead of a vulnerable lock")
	stage.stick_position.x = 9
	stage.update_flight(0, Vector2.ZERO)
	stage.update_chase_sight()
	stage.hud._process(0)
	check(stage.chase_target == null and stage.hud.sight.modulate == Color("a7ffed") and stage.sight_pixel.is_equal_approx(stage.camera.unproject_position(stage.aim_point())), "Steering clear releases the lock and restores free aim")

func run() -> void:
	var psx := root.get_node("PSX")
	psx.saves.storage_root = "res://.godot/meridian-slots-" + str(Time.get_ticks_usec())
	change_scene_to_file(SCENE)
	await scene_changed
	await frames(3)
	var stage := current_scene
	var hud: Node = stage.hud
	var battle: Node = stage.battle
	check(stage.can_save() and not stage.started, "Sortie opens at a checkpoint")
	hud.start()
	check(stage.started and not hud.panel.visible, "Start launches sortie")
	var at: Vector2 = stage.camera.unproject_position(stage.hero.position)
	Input.action_press("vs_right")
	Input.action_press("vs_fire")
	await frames(12)
	Input.action_release("vs_right")
	check(stage.camera.unproject_position(stage.hero.position).x > at.x and battle.bolts.size() > 0, "Side view moves right and fires while flying")
	hud.toggle_pause()
	var before: float = stage.distance
	await frames(12)
	check(is_equal_approx(stage.distance, before), "Pause freezes flight")
	hud.toggle_pause()
	var shield: int = stage.hero.health.current
	battle.shoot(stage.hero.position, Vector3.FORWARD, true)
	await frames(2)
	check(stage.hero.health.current == shield - 1, "Hostile fire damages hull")
	battle.shoot(stage.hero.position + Vector3.UP, Vector3.RIGHT, true)
	Input.action_press("vs_pulse")
	await frames(2)
	Input.action_release("vs_pulse")
	check(stage.pulse_left > 0 and not battle.bolts.any(func(b): return b.get_meta("hostile")), "Pulse clears nearby hostile rounds and enters cooldown")
	check(not stage.can_save(), "In-flight saving waits for checkpoint")
	# Fly and fire through the full authored route. Steer toward each attack lane
	# and keep the chase cursor on the moving core.
	var visited := {}
	var blend_seen := {}
	var saw_carrier := false
	var serviced := false
	var last_camera: Quaternion = stage.camera.quaternion
	var max_step := 0.0
	for i in 7200:
		var index: int = stage.leg_index
		if stage.notice.begins_with("Gate cleared"): serviced = true
		visited[index] = true
		if index > 0 and stage.leg_time > 0.1 and stage.leg_time < stage.leg.blend_seconds - 0.1:
			blend_seen[index] = true
		max_step = maxf(max_step, last_camera.angle_to(stage.camera.quaternion))
		last_camera = stage.camera.quaternion
		var desired := Vector2(-4, sin(i * 0.018) * 2.3)
		if index == 1: desired = Vector2(sin(i * 0.022) * 4.2, -2.6)
		if index == 2: desired = Vector2(2.5, 0.4)
		for foe in battle.contacts:
			if foe.boss:
				saw_carrier = true
				desired = Vector2(foe.position.x, foe.position.y - 2.8) / 1.7
		steer(desired - stage.stick_position)
		var nearby: bool = battle.bolts.any(func(b): return b.get_meta("hostile") and b.position.distance_to(stage.hero.position) < 3.5)
		if nearby and stage.pulse_left <= 0: Input.action_press("vs_pulse")
		else: Input.action_release("vs_pulse")
		await physics_frame
		if stage.finished: break
	Input.action_release("vs_fire")
	Input.action_release("vs_pulse")
	steer(Vector2.ZERO)
	check(visited.size() == 3 and blend_seen.size() == 2 and max_step < 0.12, "All three perspectives blend continuously in the same stage")
	check(serviced, "Flying through the chase gate earns its service bonus")
	check(saw_carrier and stage.carrier_down and stage.won, "Default cannon can defeat the shielded carrier in live flight")
	check(stage.score >= 1800 and psx.get_flag(stage.clear_key()), "Victory awards score and persists clear record")
	if stage.won:
		var saved: Dictionary = psx.saves.save_slot(1, stage.hero, stage.title)
		check(saved.ok, "Results can be saved")
	stage.retry()
	check(not stage.started and stage.leg_index == 0 and battle.contacts.is_empty() and stage.hero.health.current == stage.hero.health.maximum, "Replay restores starting flight state")
	hud.start()
	battle.spawn_carrier()
	var carrier: Node3D = battle.contacts.back()
	var hp: int = carrier.hp
	battle.damage(carrier, 1)
	check(carrier.hp == hp, "Carrier shield absorbs cannon hits during its opening volley")
	carrier.fly(2.0)
	battle.damage(carrier, 1)
	check(carrier.hp == hp - 1, "Lit core takes cannon damage between volleys")
	stage.hero.receive_hit(stage.hero.health.maximum)
	check(stage.finished and not stage.won and hud.panel.visible, "Defeat opens retry menu")
	if stage.hero.dead and psx.get_flag(stage.clear_key()):
		var loaded: Dictionary = await psx.saves.load_slot(1)
		check(loaded.ok and current_scene.finished and current_scene.won, "Loading a cleared sortie restores results")
	check_chase_aim(current_scene)
	var base := "res://.godot/meridian-game-" + str(Time.get_ticks_usec())
	for examples in [false, true]:
		var folder := base + ("/sample" if examples else "/blank")
		var result := BUILDER.create_game("Flight", "vector_shmup", folder, {"examples": examples})
		check(result.error == OK, "Wizard builds " + folder.get_file())
		if result.error != OK: continue
		change_scene_to_file(result.entry)
		await scene_changed
		check(current_scene.has_node("PlayerManager") and current_scene.legs.size() == (3 if examples else 1), "Generated starter has requested legs and PlayerManager")
		check(current_scene.profile.controls.resource_path == folder + "/content/controls.tres", "Generated game owns editable bindings")
		var added := BUILDER.add_room(result.game)
		check(added.error == OK, "Add room builds an independent practice stage")
	print("Copper Meridian checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)
