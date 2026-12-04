extends SceneTree

const BASE := "res://examples/action_rpg/"
const BUILDER = preload("res://addons/psx_toolkit/editor/game_builder.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, description: String) -> void:
	print("PASS " if condition else "FAIL ", description)
	if not condition: failures += 1

func frames(count: int) -> void:
	for i in count: await physics_frame

func press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func _run() -> void:
	var psx := root.get_node("PSX")
	psx.saves.storage_root = "res://.godot/ward-slots-" + str(Time.get_ticks_usec())
	change_scene_to_file(BASE + "relay.tscn")
	await scene_changed
	await frames(8)
	var hero: PSXActionRPGPlayer = current_scene.get_node("Player")
	var camera := root.get_camera_3d()
	var entry_eye := camera.global_position
	var gallery_size := camera.size
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene")
	check(hero.combat.weapon() != null, "Sidearm equipped on entry")
	check(not current_scene.get_node("Airlock").activate(hero), "Airlock requires relay power")
	hero.position = Vector3(-5, 0.05, 0.7)
	await frames(24)
	check(camera.global_position.distance_to(entry_eye) > 2.0 and camera.global_position.x < entry_eye.x, "Gallery camera follows the approach to the relay")
	press(&"sh_interact")
	check(psx.get_flag(current_scene.relay_flag), "Interaction restores relay")
	var saved: Dictionary = psx.saves.save_slot(1, hero, "Final Broadcast")
	check(saved.ok, "Save slot records field progress")
	hero.position = Vector3(0, 0.05, -4.8)
	await frames(4)
	press(&"sh_interact")
	await scene_changed
	await frames(45)
	hero = current_scene.get_node("Player")
	camera = root.get_camera_3d()
	check(camera.size > gallery_size and camera.size > current_scene.get_node("Cameras").base_size, "Arena opens the frame for a distant target")
	check(current_scene.wave == 1 and not current_scene.get_node("Spindle").visible, "First wave enters with boss dormant")
	check(not current_scene.get_node("Uplink").activate(hero), "Uplink waits for containment")
	var start := hero.global_position
	Input.action_press("sh_right")
	Input.action_press("sh_run")
	Input.action_press("sh_fire")
	await frames(22)
	Input.action_release("sh_right")
	Input.action_release("sh_run")
	Input.action_release("sh_fire")
	var hit := false
	for enemy in get_nodes_in_group("sh_enemy"):
		hit = hit or enemy.current < enemy.maximum_health
	check(start.distance_to(hero.global_position) > 1.4 and hit, "Running moves the actor while auto-aimed shots deal damage")
	hero.charge = 99
	press(&"ar_command")
	check(not hero.choosing, "Commands require a full gauge")
	hero.charge = 100
	press(&"ar_command")
	var foe: Node3D = current_scene.get_node("Needle")
	var previous := foe.global_position
	var command_view := camera.global_transform
	await frames(12)
	check(hero.choosing and psx.player_locked and previous.is_equal_approx(foe.global_position), "Command selection freezes threats")
	check(command_view.is_equal_approx(camera.global_transform), "Command selection holds the camera")
	press(&"sh_down")
	press(&"sh_interact")
	check(hero.choosing and hero.charge == 100, "Mend at full health preserves charge")
	hero.health.receive(30)
	press(&"sh_interact")
	check(hero.health.current == hero.health.maximum and not hero.choosing and hero.charge == 0, "Mend heals and resumes battle")
	hero.charge = 100
	hero.position = foe.global_position + Vector3(1.8, 0, 0)
	var hp: int = foe.current
	press(&"ar_command")
	press(&"sh_interact")
	check(foe.current < hp and hero.charge == 0, "Arc Burst damages nearby hostiles and spends charge")
	for enemy in get_nodes_in_group("sh_enemy"):
		if enemy.wave == 1: enemy.receive_hit(999, hero)
	await frames(2)
	var boss := current_scene.get_node("Spindle")
	check(current_scene.wave == 2 and boss.visible, "Clearing the room activates the spindle wave")
	hero.position = boss.position + Vector3(2.5, 0, 0)
	boss.recovery = 0
	await frames(2)
	check(boss.windup > 0, "Spindle telegraphs its pulse")
	hero.position = Vector3(-7, 0.02, 4)
	var safe_hp := hero.health.current
	await frames(80)
	check(hero.health.current == safe_hp and boss.windup <= 0, "Leaving the warning ring evades damage")
	for enemy in get_nodes_in_group("sh_enemy"): enemy.receive_hit(999, hero)
	await frames(2)
	hero.position = Vector3(0, 0.04, -5)
	press(&"sh_interact")
	check(current_scene.secured and current_scene.get_node("HUD").panel.visible, "Transmitting after both waves opens the result")
	var replay := root.gui_get_focus_owner() as Button
	replay.pressed.emit()
	await scene_changed
	await frames(4)
	hero = current_scene.get_node("Player")
	check(current_scene.wave == 1 and not psx.player_locked, "Replay starts a fresh encounter")
	hero.receive_hit(hero.health.maximum)
	var retry := root.gui_get_focus_owner() as Button
	check(hero.dead and retry != null and retry.text.begins_with("Retry"), "Defeat offers an immediate retry")
	retry.pressed.emit()
	await scene_changed
	await frames(4)
	hero = current_scene.get_node("Player")
	check(not hero.dead and hero.health.current == hero.health.maximum, "Retry restores the player")
	# Strafe a circuit through both waves using only the starter pistol.
	Input.action_press("sh_fire")
	Input.action_press("sh_run")
	for lap in 12:
		for direction in ["sh_right", "sh_up", "sh_left", "sh_down"]:
			Input.action_press(direction)
			# Turn at the edge of the circuit even when a reload slows the stride.
			for step in 240:
				await frames(1)
				if current_scene.secured or hero.dead: break
				if hero.combat.rounds == 0 and hero.combat.reload_left <= 0 and hero.charge >= 100:
					Input.action_release("sh_fire")
					press(&"ar_command")
					press(&"sh_interact")
					await frames(2)
					Input.action_press("sh_fire")
				if direction == "sh_right" and hero.position.x >= 6: break
				if direction == "sh_up" and hero.position.z <= -3.5: break
				if direction == "sh_left" and hero.position.x <= -6: break
				if direction == "sh_down" and hero.position.z >= 3.5: break
			Input.action_release(direction)
			if current_scene.secured or hero.dead: break
		if current_scene.secured or hero.dead: break
	Input.action_release("sh_run")
	Input.action_release("sh_fire")
	check(current_scene.secured and not hero.dead, "Both waves are beatable through live movement and pistol input")
	var loaded: Dictionary = await psx.saves.load_slot(1)
	await frames(8)
	check(loaded.ok and current_scene.scene_file_path == BASE + "relay.tscn" and psx.get_flag(current_scene.relay_flag), "Loading restores gallery and relay state")
	var folder := "res://.godot/ward-game-" + str(Time.get_ticks_usec())
	for example in [false, true]:
		var path := folder + ("/sample" if example else "/blank")
		var result := BUILDER.create_game("Test ward", "action_rpg", path, {"examples": example})
		check(result.error == OK, "Wizard generates " + path.get_file())
		if result.error != OK: continue
		change_scene_to_file(result.entry)
		await scene_changed
		await frames(5)
		hero = current_scene.get_node("Player")
		check(current_scene.has_node("PlayerManager") and current_scene.has_node("Relay") == example, "Manager and requested scene content installed")
		check(hero.profile.controls.resource_path == path + "/content/controls.tres" and hero.profile == current_scene.profile, "Generated scenes share their own editable profile")
		var room := BUILDER.add_room(result.game)
		check(room.error == OK, "Add room builds from template")
	check(ProjectSettings.get_setting("application/run/main_scene") == main_scene, "Verification preserves the main scene")
	print("Final Broadcast checks: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
