extends SceneTree
var psx: Node
var hero: PSXFPSPlayer
var checks := 0
var failures := 0
func _initialize() -> void: _run.call_deferred()
func frames(count: int) -> void:
	for frame in count: await physics_frame
func action(name: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new(); event.action = name; event.pressed = pressed; Input.parse_input_event(event); Input.flush_buffered_events(); await frames(2)
func face(at: Vector3) -> void:
	var offset := at - hero.cameras.shoulder.global_position
	hero.cameras.yaw = atan2(offset.x, offset.z); hero.cameras.pitch = atan2(offset.y, Vector2(offset.x, offset.z).length()); hero.cameras.track(0)
func _run() -> void:
	psx = root.get_node("PSX"); psx.saves.storage_root = "user://fps-check/" + str(Time.get_ticks_usec())
	change_scene_to_file("res://examples/fps/outpost.tscn"); await scene_changed; await frames(8)
	hero = current_scene.get_node("Player"); hero.health.vulnerable = false
	var guard: PSXHorrorEnemy = current_scene.get_node("Guard"); guard.set_physics_process(false)
	await capture("outpost")
	_check(hero.profile is PSXFPSProfile and hero.inventory.count(&"pistol") == 1, "FPS starts with its own profile and shared inventory")
	_check(root.get_camera_3d() == hero.cameras.shoulder and is_equal_approx(hero.cameras.shoulder.global_position.y - hero.global_position.y, 1.55), "First-person camera follows the player's eye height")
	_check(hero.combat.loaded() == 8 and hero.inventory.count(&"rounds") == 56, "Initial magazine draws exactly eight rounds from reserve")
	var start := hero.position; var yaw := hero.cameras.yaw
	Input.action_press("sh_right"); await frames(12); Input.action_release("sh_right")
	_check(hero.position.x > start.x + 0.5 and is_equal_approx(yaw, hero.cameras.yaw), "Strafing moves without turning the camera")
	start = hero.position; Input.action_press("sh_look_right"); await frames(12); Input.action_release("sh_look_right")
	_check(hero.position.distance_to(start) < 0.02 and absf(hero.cameras.yaw - yaw) > 0.1, "Right stick changes aim without moving")
	yaw = hero.cameras.yaw
	var motion := InputEventMouseMotion.new(); motion.relative = Vector2(30, -20); motion.screen_relative = motion.relative; Input.parse_input_event(motion); Input.flush_buffered_events(); await frames(3)
	if DisplayServer.get_name() != "headless": _check(absf(hero.cameras.yaw - yaw) > 0.05 and hero.cameras.pitch > 0.02, "Captured mouse looks horizontally and vertically")
	hero.cameras.look(Vector2(0, -100)); _check(hero.cameras.pitch <= deg_to_rad(85), "Vertical aim clamps before the camera flips")
	Input.action_press("sh_aim"); Input.action_press("sh_left"); start = hero.position; await frames(10); Input.action_release("sh_left")
	_check(hero.position.distance_to(start) > 0.2 and hero.cameras.shoulder.fov == 55, "Zoom allows strafing and uses its separate FOV")
	Input.action_release("sh_aim"); start = hero.position; await action("sh_jump"); await frames(8)
	_check(hero.position.y > start.y + 0.3, "Remappable jump uses physical vertical movement")
	await frames(60)
	hero.position = Vector3(0, 0.02, 5); hero.facing = Vector3.FORWARD; hero.after_spawn(); guard.position = Vector3(0, 0.02, -1); await frames(8)
	hero.combat.cooldown = 0
	_check(hero.combat.fire() and guard.current == 50 and hero.combat.loaded() == 7, "Hip fire hits the centered enemy and spends one magazine round")
	var wall := StaticBody3D.new(); wall.position = Vector3(0, 1.5, 2); preload("res://addons/psx_toolkit/editor/rail_builder.gd")._shape(wall, Vector3(4, 3, 0.3)); current_scene.add_child(wall); await frames(3); hero.combat.cooldown = 0
	_check(hero.combat.fire() and guard.current == 50, "Solid cover blocks hitscan damage")
	wall.queue_free(); await frames(3)
	guard.position.y = 2; face(guard.position + Vector3.UP * 1.1); await frames(3); hero.combat.cooldown = 0
	_check(hero.combat.fire() and guard.current == 25, "Vertical aim can hit an elevated target")
	guard.position.y = 0.02; face(guard.position + Vector3.UP * 1.1); await frames(3); hero.combat.cooldown = 0
	Input.action_press("sh_fire"); await frames(30); Input.action_release("sh_fire")
	_check(hero.combat.loaded() == 4 and guard.current == 0, "Semi-automatic pistol fires once while its trigger stays held")
	var reserve: int = hero.inventory.count(&"rounds")
	_check(hero.combat.reload() and not hero.combat.fire(), "Reload prevents firing until it completes")
	hero.prepare_save_menu(); _check(hero.combat.reload_left == 0 and hero.inventory.count(&"rounds") == reserve, "Opening a menu cancels reload without spending reserve")
	await frames(3); await action("fps_reload"); await frames(70)
	_check(hero.combat.loaded() == 8 and hero.inventory.count(&"rounds") == reserve - 4, "Reload input transfers only missing rounds on completion")
	var rifle: Node = current_scene.get_node("Rifle"); hero.position = rifle.position + Vector3(0, 0.02, 1); hero.facing = Vector3.FORWARD; hero.after_spawn(); await frames(5)
	_check(hero.nearest() == rifle, "Nearby forward pickups are selected by the interaction prompt")
	await action("sh_interact"); _check(hero.inventory.count(&"rifle") == 1 and psx.get_flag(&"fps:rifle_taken"), "Interact collects a weapon through the shared pickup system")
	await action("fps_next"); _check(hero.inventory.equipped(&"weapon").id == &"rifle", "Weapon cycle selects another owned weapon")
	var before: int = hero.combat.loaded(); Input.action_press("sh_fire"); await frames(24); Input.action_release("sh_fire")
	_check(hero.combat.loaded() < before - 1, "Automatic rifle fires repeatedly while held")
	_check(hero.combat.reload(), "Partly used rifle can start reloading")
	await action("fps_previous"); _check(hero.inventory.equipped(&"weapon").id == &"pistol" and hero.combat.reload_left == 0, "Changing weapon cancels reload and preserves separate magazines")
	var rounds: int = hero.combat.loaded(); await action("sh_pause")
	_check(hero.paused and psx.player_locked and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Pause releases the mouse and locks gameplay")
	_check(not hero.combat.fire() and hero.combat.loaded() == rounds, "Paused combat cannot consume ammunition")
	await action("sh_pause"); _check(not hero.paused and not psx.player_locked and (DisplayServer.get_name() == "headless" or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED), "Resume recaptures the mouse and restores movement")
	var inventory_event := InputEventAction.new(); inventory_event.action = &"sh_inventory"; inventory_event.pressed = true; current_scene.get_node("InventoryUI")._input(inventory_event)
	_check(psx.player_locked and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Inventory uses the existing visual menu and releases the mouse")
	await capture("inventory")
	current_scene.get_node("InventoryUI")._input(inventory_event); await frames(3)
	_check(not psx.player_locked and (DisplayServer.get_name() == "headless" or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED), "Closing inventory safely resumes first-person play")
	_check(not current_scene.get_node("Exit").activate(hero), "Reactor door requires its access card")
	_check(current_scene.get_node("AccessCard").activate(hero), "Access card can be collected")
	_check(current_scene.get_node("Armor").activate(hero) and hero.inventory.equip(&"armor", &"armor"), "Armor pickup equips through shared inventory")
	hero.health.vulnerable = true; hero.health.invulnerability = 0; var hp := hero.health.current; hero.receive_hit(10); _check(hero.health.current == hp - 6, "Equipped armor reduces incoming shooter damage")
	hero.health.vulnerable = false
	current_scene.get_node("Exit").activate(hero)
	while psx.player_locked: await process_frame
	await frames(5); hero = current_scene.get_node("Player"); hero.health.vulnerable = false
	_check(current_scene.name == "Reactor" and hero.combat.loaded() == rounds, "Room transition retains the equipped weapon's magazine")
	await capture("reactor")
	for enemy in get_nodes_in_group("sh_enemy"): enemy.set_physics_process(false)
	var boss: PSXHorrorEnemy = current_scene.get_node("Guardian"); hero.position = Vector3(0, 0.02, -2); hero.facing = Vector3.FORWARD; hero.after_spawn(); await frames(5)
	hero.inventory.equip(&"weapon", &"rifle"); hero.inventory.grant(load("res://examples/fps/rounds.tres"), 80)
	hero.combat.reload(); hero.combat.tick(10, {})
	for shot in 16: hero.combat.cooldown = 0; hero.combat.fire()
	_check(boss.current == 0 and psx.get_flag(&"fps:guardian"), "Weapon attacks defeat the guardian and persist its clear flag")
	_check(current_scene.get_node("Core").activate(hero), "Defeated guardian unlocks the objective reward")
	var saved_rounds: int = hero.combat.loaded(); var saved_reserve: int = hero.inventory.count(&"rounds")
	_check(psx.saves.save_slot(1, hero, "Chapter 1: Reactor secure").ok, "FPS uses the shared save-slot format")
	hero.combat.cooldown = 0; hero.combat.fire(); hero.health.current = 1
	var restored: Dictionary = await psx.saves.load_slot(1); await frames(5); hero = current_scene.get_node("Player")
	_check(restored.ok and hero.combat.loaded() == saved_rounds and hero.inventory.count(&"rounds") == saved_reserve and hero.health.current > 1, "Loading restores magazine, reserve and health without a free refill")
	_check(current_scene.get_node("Guardian").current == 0 and not current_scene.get_node("Core").available(), "Loaded boss and pickup progress remains complete")
	current_scene.get_node("Exit").activate(hero)
	while psx.player_locked: await process_frame
	await frames(10); hero = current_scene.get_node("Player")
	_check(current_scene.get_node("Uplink").activate(hero) and psx.get_flag(&"fps:complete"), "Returning the reactor core completes the two-room sample")
	_check(current_scene.get_node("SaveTerminal").activate(hero) and psx.saves.menu.is_open, "Save terminal opens the existing multi-slot menu")
	psx.saves.menu.close(); await frames(3)
	hero._die(); _check(hero.dead and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and current_scene.get_node("HUD").panel.visible, "Defeat releases the mouse and offers the shared load screen")
	current_scene.queue_free(); await process_frame
	print("FPS checks: %d passed, %d failed" % [checks - failures, failures]); quit(0 if failures == 0 else 1)
func capture(label: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args(): return
	for frame in 3: await process_frame
	RenderingServer.force_draw(true)
	DirAccess.make_dir_recursive_absolute("res://tests/artifacts/fps")
	_check(root.get_texture().get_image().save_png("res://tests/artifacts/fps/" + label + ".png") == OK, "Captured FPS " + label)
func _check(value: bool, label: String) -> void:
	checks += 1
	if value: print("PASS: ", label)
	else: failures += 1; push_error("FAIL: " + label)
