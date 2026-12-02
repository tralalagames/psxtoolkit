extends SceneTree
var psx: Node
var checks := 0
var failures := 0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX"); psx.saves.storage_root = "user://action3d-tests/" + str(Time.get_ticks_usec())
	change_scene_to_file("res://examples/action_3d/plaza.tscn"); await scene_changed; await frames(10)
	var hero: PSXAction3DPlayer = current_scene.get_node("Player")
	var scout: PSXHorrorEnemy = current_scene.get_node("Scout"); scout.set_physics_process(false)
	_check(hero.profile is PSXAction3DProfile and hero.inventory.count(&"buster") == 1, "Third-person starter composes its own profile with shared inventory")
	_check(hero.cameras is PSXAction3DCamera and root.get_camera_3d() == hero.cameras.shoulder, "Exploration uses the authored follow-camera component")
	var start := hero.position; var yaw := hero.cameras.yaw
	Input.action_press("sh_right"); await frames(10); Input.action_release("sh_right")
	_check(hero.position.distance_to(start) > 0.4 and is_equal_approx(hero.cameras.yaw, yaw), "Left stick moves independently without turning the aim")
	start = hero.position; Input.action_press("sh_look_right"); await frames(10); Input.action_release("sh_look_right")
	_check(hero.position.distance_to(start) < 0.01 and absf(hero.cameras.yaw - yaw) > 0.1, "Right stick aims without moving the player")
	Input.action_press("sh_aim"); Input.action_press("sh_left"); start = hero.position; await frames(10); Input.action_release("sh_left"); Input.action_release("sh_aim")
	_check(hero.position.distance_to(start) > 0.3, "Focus aim still permits movement and strafing")
	start = hero.position; Input.action_press("sh_jump"); await frames(8); Input.action_release("sh_jump")
	_check(hero.position.y > start.y + 0.5, "Jump works through the shared remappable action")
	await frames(60)
	hero.global_position = Vector3(0, 0.02, 5); hero.facing = Vector3.FORWARD; hero.after_spawn(); scout.position = Vector3(0, 0.02, -1); await frames(8)
	hero.cameras.shoulder.look_at(scout.position + Vector3.UP * 1.2)
	hero.combat.cooldown = 0
	_check(hero.combat.fire() and scout.current == 36, "Buster fires without holding aim and damages the reticle target")
	var owned: Dictionary = psx.inventory.duplicate()
	Input.action_press("sh_fire"); Input.action_press("sh_right"); start = hero.position; await frames(25); Input.action_release("sh_fire"); Input.action_release("sh_right")
	_check(hero.position.distance_to(start) > 1 and psx.inventory == owned, "Player can fire while moving; energy buster does not consume bag items")
	var wall := StaticBody3D.new(); wall.position = hero.position + Vector3(0, 1.5, 1.6)
	preload("res://addons/psx_toolkit/editor/rail_builder.gd")._shape(wall, Vector3(4, 3, 0.3)); current_scene.add_child(wall); await frames(2)
	hero.cameras.yaw = PI; hero.cameras.pitch = 0; (hero.cameras as PSXAction3DCamera).track(0)
	_check(hero.cameras.shoulder.global_position.z < wall.global_position.z, "Follow camera retracts in front of nearby walls")
	wall.queue_free(); await frames(2)
	# Play the three jumps using actual input and collisions.
	hero.position = Vector3(-7, 0.03, 7); hero.velocity = Vector3.ZERO; hero.facing = Vector3.FORWARD; hero.cameras.snap(); await frames(8)
	for target_z in [5.0, 2.7, 0.4]: await jump_to(hero, target_z)
	_check(hero.is_on_floor() and hero.position.y > 2.3 and hero.position.distance_to(current_scene.get_node("RelayCell").position) < 1, "Three real jumps reach the elevated relay-cell platform")
	await action("sh_interact")
	_check(hero.inventory.count(&"relay_cell") == 1, "Context interaction collects the reachable objective")
	_check(current_scene.get_node("Relay").activate(hero) and psx.get_flag(&"action3d:ruins_open"), "Relay puzzle consumes its cell and unlocks the ruin")
	_check(not current_scene.get_node("Upgrade").activate(hero), "Upgrade shop requires the authored currency price")
	current_scene.get_node("Shards0").activate(hero); current_scene.get_node("Shards1").activate(hero)
	_check(current_scene.get_node("Upgrade").activate(hero) and hero.inventory.count(&"shards") == 0 and hero.inventory.equipped(&"weapon").id == &"buster_mk2", "Currency purchase grants and equips the upgraded weapon atomically")
	_check(not current_scene.get_node("Upgrade").activate(hero), "Purchased upgrade cannot be duplicated")
	hero.position = Vector3(0, 0.05, 7); await frames(12)
	hero.health.current = 72
	_check(psx.saves.save_slot(1, hero, "Chapter 1: The sleeping beacon").ok, "Shared slot saves upgraded equipment, currency and quest progress")
	current_scene.get_node("HUD").toggle_pause()
	start = hero.position; Input.action_press("sh_up"); await frames(5); Input.action_release("sh_up")
	_check(psx.player_locked and hero.paused and hero.position == start and not hero.combat.fire(), "Pause freezes movement, combat and camera controls")
	current_scene.get_node("HUD").toggle_pause(); await frames(3)
	await action("sh_inventory")
	_check(current_scene.get_node("InventoryUI").screen.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Inventory releases mouse capture while it is open")
	await action("sh_inventory"); await frames(3)
	_check((DisplayServer.get_name() == "headless" or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED) and not psx.player_locked, "Closing the inventory restores free aim (mouse capture checked with a display)")
	await psx.enter_adventure_room("res://examples/action_3d/ruins.tscn"); hero = current_scene.get_node("Player"); await frames(10)
	_check(hero.health.current == 72 and hero.inventory.equipped(&"weapon").id == &"buster_mk2", "Ruin transition preserves health and equipment")
	var guardian: PSXHorrorEnemy = current_scene.get_node("Guardian")
	for enemy in get_nodes_in_group("sh_enemy"): enemy.set_physics_process(false)
	hero.set_physics_process(false); hero.position = Vector3(0, 0.02, -2)
	hero.health.invulnerability = 0; guardian.ranged_cooldown = 0; guardian._physics_process(0.02)
	var health := hero.health.current
	await create_timer(1).timeout
	_check(hero.health.current < health, "Ranged enemies launch damaging projectiles that travel through 3D space")
	_check(not current_scene.get_node("AncientCore").activate(hero), "Ancient core requires defeating the guardian")
	guardian.receive_hit(180)
	_check(current_scene.get_node("AncientCore").activate(hero), "Guardian victory unlocks the return quest item")
	await psx.enter_adventure_room("res://examples/action_3d/plaza.tscn"); hero = current_scene.get_node("Player"); await frames(10)
	_check(current_scene.get_node("CoreTerminal").activate(hero) and psx.get_flag(&"action3d:complete"), "Returning the core completes the plaza-to-ruin adventure loop")
	await psx.saves.load_slot(1); hero = current_scene.get_node("Player"); await frames(10)
	_check(hero.health.current == 72 and hero.inventory.equipped(&"weapon").id == &"buster_mk2" and psx.get_flag(&"action3d:ruins_open") and not psx.get_flag(&"action3d:complete"), "Loading restores the saved adventure point and rolls back later progress")
	_check(not hero.aiming and not hero.paused and root.get_camera_3d() == hero.cameras.shoulder, "Load restores the follow camera with clean input state")
	current_scene.get_node("HUD").toggle_pause()
	var return_button := current_scene.get_node("HUD").content.get_child(2) as Button
	_check(return_button.text == hero.profile.menu_caption, "Pause screen uses the configurable main-menu destination")
	return_button.pressed.emit(); await scene_changed
	_check(current_scene.scene_file_path == "res://examples/timeline/workshop.tscn" and not psx.player_locked, "Pause menu releases gameplay ownership when returning to workshop")
	current_scene.queue_free(); await process_frame; await process_frame
	print("3D action checks: %d passed, %d failed" % [checks - failures, failures]); quit(0 if failures == 0 else 1)
func frames(count: int) -> void:
	for frame in count: await physics_frame
func jump_to(hero: PSXAction3DPlayer, target_z: float) -> void:
	Input.action_press("sh_jump"); Input.action_press("sh_up")
	await frames(2); Input.action_release("sh_jump")
	for frame in 65:
		if hero.position.z <= target_z: break
		await physics_frame
	Input.action_release("sh_up")
	for frame in 65:
		await physics_frame
		if hero.is_on_floor(): break
func action(name: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new(); event.action = name; event.pressed = pressed; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func _check(value: bool, text: String) -> void:
	checks += 1
	if value: print("PASS: ", text)
	else: failures += 1; push_error("FAIL: " + text)
