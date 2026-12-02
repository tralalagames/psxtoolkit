extends SceneTree
var checks := 0
var failures := 0
var psx: Node
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX"); psx.saves.storage_root = "user://horror-tests/" + str(Time.get_ticks_usec())
	change_scene_to_file("res://examples/survival_horror/entrance.tscn"); await scene_changed
	for frame in 12: await physics_frame
	var hero: PSXHorrorPlayer = current_scene.get_node("Player")
	var enemy: PSXHorrorEnemy = current_scene.get_node("HallSpecimen")
	enemy.set_physics_process(false)
	_check(hero.inventory.count(&"handgun_ammo") == 18 and hero.inventory.used_slots() == 3, "Starter inventory grants once and occupies real slots")
	_check(hero.inventory.equipped(&"weapon").behavior is PSXHorrorWeapon, "Pistol uses replaceable weapon resource and shared equipment")
	_check(hero.health.current == 100 and hero.is_on_floor(), "Player has shared health and 3D floor collision")
	_check(InputMap.action_get_events("sh_aim").any(func(e): return e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_LEFT), "L2 is mapped to aim")
	_check(InputMap.action_get_events("sh_fire").any(func(e): return e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_RIGHT), "R2 is mapped to fire")
	var start := hero.position
	Input.action_press("sh_right"); await _frames(12); Input.action_release("sh_right")
	_check(hero.position.distance_to(start) > 0.3, "Exploration allows free camera-relative 3D movement")
	Input.action_press("sh_aim"); await _frames(2)
	start = hero.position
	Input.action_press("sh_left"); await _frames(10); Input.action_release("sh_left")
	_check(hero.aiming and hero.position.distance_to(start) < 0.001 and hero.velocity == Vector3.ZERO, "Holding aim stops translation and left stick controls facing")
	var old_camera := root.get_camera_3d()
	hero.position.z = -4; hero.cameras.select_fixed()
	_check(root.get_camera_3d() == old_camera, "Fixed camera cannot cut while aiming")
	Input.action_release("sh_aim"); await _frames(3)
	_check(root.get_camera_3d() != old_camera, "Releasing aim selects the current room zone")
	hero.switch_view(); Input.action_press("sh_aim"); await _frames(2)
	var pitch := hero.cameras.pitch
	start = hero.position; Input.action_press("sh_up"); await _frames(10); Input.action_release("sh_up")
	_check(hero.cameras.pitch > pitch and hero.position.distance_to(start) < 0.001, "Shoulder aiming supports vertical aim without walking")
	_check(root.get_camera_3d() == hero.cameras.shoulder, "Secondary combat view uses the shoulder camera")
	Input.action_release("sh_aim"); await _frames(2)
	hero.set_physics_process(false); hero.position = Vector3(0, 0.02, 3.5); hero.facing = Vector3.FORWARD
	hero.combat_view = 0; hero.cameras.snap()
	_check(not hero.combat.fire(), "Firing without aim is rejected")
	enemy.position = Vector3(0, 0.02, -2); await _frames(2)
	hero.set_aiming(true)
	var ammo := hero.inventory.count(&"handgun_ammo")
	_check(hero.combat.fire() and enemy.current == 35 and hero.inventory.count(&"handgun_ammo") == ammo - 1, "Fixed-camera shot damages its target and consumes one round")
	_check(not hero.combat.fire() and hero.inventory.count(&"handgun_ammo") == ammo - 1, "Fire cooldown prevents double-spending ammunition")
	var wall := StaticBody3D.new(); wall.position = Vector3(0, 1, 0)
	preload("res://addons/psx_toolkit/editor/rail_builder.gd")._shape(wall, Vector3(2, 2, 0.3)); current_scene.add_child(wall); await _frames(2)
	hero.combat.cooldown = 0; hero.combat.fire()
	_check(enemy.current == 35, "World collision blocks bullets")
	wall.queue_free(); await _frames(2)
	hero.switch_view(); hero.cameras.shoulder.look_at(enemy.global_position + Vector3.UP * 1.2)
	hero.combat.cooldown = 0; hero.combat.fire()
	_check(enemy.current == 10, "Shoulder reticle ray and muzzle ray hit the intended target")
	hero.combat.cooldown = 0; hero.combat.fire()
	_check(enemy.current == 0 and psx.get_flag(&"horror:hall_clear") and enemy.collision_layer == 0, "Defeated enemy records progress and stops blocking the room")
	psx.player_locked = true; hero.combat.cooldown = 0
	_check(not hero.combat.fire(), "Menus and transitions block combat")
	psx.player_locked = false; hero.set_aiming(false)
	var ammo_item := load("res://examples/survival_horror/handgun_ammo.tres") as PSXItem
	_check(not hero.inventory.grant(ammo_item, 40), "Stack limit rejects an oversized grant atomically")
	_check(not psx.grant_item(ammo_item, 40), "Direct shared inventory grants obey capacity rules")
	_check(not await psx.give_item(ammo_item, 40, &"oversized_award") and not psx.granted_awards.has(&"oversized_award"), "Cutscene awards cannot overflow or consume their once-only key")
	var old_capacity := hero.profile.inventory_capacity; hero.profile.inventory_capacity = 3
	_check(not current_scene.get_node("Fuse").activate(hero) and not psx.get_flag(&"horror:fuse_taken"), "Full bag leaves a puzzle pickup available")
	hero.profile.inventory_capacity = old_capacity
	_check(hero.inventory.deposit(&"herb") and hero.inventory.count(&"herb") == 0 and hero.inventory.storage()["herb"] == 2, "Storage box frees a slot and retains its stack")
	_check(hero.inventory.withdraw(&"herb") and hero.inventory.count(&"herb") == 2, "Stored items can be withdrawn without duplication")
	_check(not current_scene.get_node("PowerPanel").activate(hero), "Puzzle refuses to complete without its required item")
	_check(current_scene.get_node("Fuse").activate(hero), "Pickup grants its authored item")
	_check(current_scene.get_node("PowerPanel").activate(hero) and hero.inventory.count(&"fuse") == 0 and psx.get_flag(&"horror:power"), "Puzzle consumes the fuse and persists its completion flag")
	_check(not current_scene.get_node("PowerPanel").activate(hero), "Completed puzzle cannot consume items twice")
	_check(not current_scene.get_node("WardLock").activate(hero), "Ward lock independently requires the key")
	current_scene.get_node("WardKey").activate(hero)
	_check(current_scene.get_node("WardLock").activate(hero) and hero.inventory.count(&"ward_key") == 1, "Key puzzle supports reusable required items")
	hero.health.current = 67; hero.inventory.deposit(&"herb")
	var save: Dictionary = psx.saves.save_slot(1, hero, "Chapter 1: The silent ward")
	_check(save.ok, "Existing save service accepts horror inventory and room state")
	var info: Dictionary = psx.saves.inspect_slot(1)
	_check(info.status == "ready" and info.data.health.current == 67 and info.data.game_state.horror.storage.herb == 2, "Slot data records health and stored items")
	var corrupted: Dictionary = info.data.duplicate(true); corrupted.inventory.handgun_ammo = 100
	_check(not hero.validate_player_save(corrupted).is_empty(), "Load adapter rejects inventory incompatible with capacity rules")
	_check(current_scene.get_node("SaveRecorder").activate(hero) and psx.saves.menu.is_open, "Interactable save recorder opens the shared multi-slot menu")
	psx.saves.menu.close()
	await psx.enter_adventure_room("res://examples/survival_horror/ward.tscn")
	hero = current_scene.get_node("Player"); await _frames(12)
	_check(hero.health.current == 67 and hero.inventory.count(&"ward_key") == 1, "Room transition preserves health, items and puzzle flags")
	for foe in get_nodes_in_group("sh_enemy"): foe.set_physics_process(false)
	hero.set_physics_process(false)
	_check(not current_scene.get_node("Archive").activate(hero), "Boss-gated objective is unavailable before victory")
	var raised: PSXHorrorEnemy = current_scene.get_node("RaisedSpecimen")
	hero.position = Vector3(-6, 0.02, 2); hero.facing = Vector3.FORWARD; hero.combat_view = 1; hero.set_aiming(true)
	hero.cameras.shoulder.look_at(raised.global_position + Vector3.UP * 1.2)
	await _frames(2); hero.combat.cooldown = 0; hero.combat.fire()
	_check(raised.current == 25, "Shoulder aiming hits an elevated enemy in 3D space")
	hero.set_aiming(false); current_scene.get_node("Warden").receive_hit(125)
	_check(current_scene.get_node("Archive").activate(hero) and psx.get_flag(&"horror:complete"), "Boss defeat unlocks the final key item and objective")
	await psx.saves.load_slot(1); hero = current_scene.get_node("Player"); await _frames(10)
	_check(current_scene.name == "EntranceHall" and hero.health.current == 67, "Loading returns to the saved room and life state")
	_check(current_scene.get_node("HallSpecimen").current == 0 and psx.get_flag(&"horror:power"), "Load restores defeated enemies and solved puzzles")
	_check(not psx.get_flag(&"horror:complete") and hero.inventory.count(&"archive") == 0, "Loading rolls back progress after the save")
	_check(hero.inventory.storage()["herb"] == 2 and hero.inventory.count(&"herb") == 0, "Stored items survive scene reconstruction")
	_check(not hero.aiming and root.get_camera_3d() == hero.cameras.fixed, "Save load restores the fixed camera under the transition")
	var ui := current_scene.get_node("InventoryUI")
	await _action("sh_inventory")
	_check(ui.screen.visible and psx.player_locked, "Mapped inventory action opens the visual inventory")
	await _action("sh_inventory")
	_check(not ui.screen.visible and not psx.player_locked, "Closing inventory releases exploration")
	current_scene.get_node("HUD").open_storage()
	_check(psx.player_locked and root.gui_get_focus_owner().text == "Close", "Storage menu locks movement and receives gamepad focus")
	current_scene.get_node("HUD").close_storage()
	hero.health.invulnerability = 0; hero.receive_hit(1000)
	_check(hero.dead and current_scene.get_node("HUD").panel.visible and not hero.combat.fire(), "Defeat stops gameplay and presents load options")
	var return_button := current_scene.get_node("HUD").content.get_child(2) as Button
	_check(return_button.text == hero.profile.menu_caption, "Defeat screen uses the configurable main-menu destination")
	return_button.pressed.emit(); await scene_changed
	_check(current_scene.scene_file_path == "res://examples/timeline/workshop.tscn" and not psx.player_locked, "Defeat menu can return to the workshop cleanly")
	await create_timer(0.2).timeout
	current_scene.queue_free(); await process_frame; await process_frame
	print("Horror checks: %d passed, %d failed" % [checks - failures, failures]); quit(0 if failures == 0 else 1)
func _frames(count: int) -> void:
	for frame in count: await physics_frame
func _action(name: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new(); event.action = name; event.pressed = pressed; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
func _check(value: bool, text: String) -> void:
	checks += 1
	if value: print("PASS: ", text)
	else: failures += 1; push_error("FAIL: " + text)
