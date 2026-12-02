extends SceneTree
const ROOT := "res://lost_echoes/prototype/"
var failures := 0
func _initialize() -> void: _run.call_deferred()
func check(value: bool, message: String) -> void:
	print(("PASS: " if value else "FAIL: ") + message)
	if not value: failures += 1
func frames(count: int) -> void:
	for frame in count: await physics_frame
func _run() -> void:
	change_scene_to_file(ROOT + "courtyard.tscn"); await scene_changed
	await frames(12)
	var room := current_scene
	var hero: PSXAction3DPlayer = room.get_node("Player")
	var director := root.get_node("PSX")
	director.saves.storage_root = "res://.godot/lost-echoes-check-saves"
	check(hero.is_on_floor() and hero.health.current == 12, "Hero spawns grounded with PlayerManager health")
	check(hero.inventory.equipped(&"weapon").id == &"le_sword", "Toolkit inventory equips the sword")
	check(hero.inventory.count(&"le_moonleaf") == 3, "Starting consumables are granted once")
	var inventory_event := InputEventAction.new(); inventory_event.action = &"sh_inventory"; inventory_event.pressed = true
	room.get_node("InventoryUI")._input(inventory_event)
	check(room.get_node("InventoryUI").screen.visible and director.player_locked, "Toolkit inventory opens and locks exploration input")
	room.get_node("InventoryUI")._input(inventory_event)
	check(not room.get_node("InventoryUI").screen.visible and not director.player_locked, "Closing inventory returns control to the heroine")
	await frames(3)
	var camera := root.get_camera_3d()
	var camera_transform := camera.global_transform
	check(camera.global_basis.x.dot(Vector3.RIGHT) > 0.999, "North-up camera aligns the entrance and movement to cardinal screen axes")
	var before := hero.position
	Input.action_press("sh_right"); await frames(22); Input.action_release("sh_right")
	check(hero.position.distance_to(before) > 0.5, "Screen-relative movement advances the actual 3D body")
	check(hero.get_node("Visual/Sprite").frame / 4 == 1, "Movement selects the east-facing sprite row")
	check(camera.global_transform.is_equal_approx(camera_transform), "Walking keeps the reference camera composition")
	Input.action_press("sh_jump"); await frames(18); Input.action_release("sh_jump")
	check(hero.position.y > 0.2, "Jump input moves vertically")
	await frames(65)
	check(hero.receive_hit(5), "Toolkit health accepts damage")
	check(hero.equipment.use() and hero.health.current == 11 and hero.inventory.count(&"le_moonleaf") == 2, "Equipped consumable heals and decrements inventory")
	await _dash_checks(hero)
	await _jump_checks(hero)
	# Each row must show all four attack poses while the body and facing stay planted.
	for row in 4:
		hero.position = Vector3(0, 0.1, 3.0); await frames(8)
		hero.facing = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][row]
		var planted := hero.position
		var facing := hero.facing
		check(hero.combat.fire(), "Cardinal attack %d starts grounded" % row)
		Input.action_press("sh_right"); Input.action_press("sh_jump"); Input.action_press("sh_fire")
		var seen := {}; var held_still := true; var correct_row := true
		for frame in 35:
			await frames(1)
			if not hero.combat.is_attacking(): break
			held_still = held_still and hero.position.is_equal_approx(planted) and hero.facing.is_equal_approx(facing)
			var sprite: Sprite3D = hero.get_node("Visual/Sprite")
			correct_row = correct_row and sprite.texture.resource_path.ends_with("hero-attack.png") and int(sprite.frame / 4) == row
			seen[sprite.frame % 4] = true
		for action in ["sh_right", "sh_jump", "sh_fire"]: Input.action_release(action)
		check(held_still and correct_row and seen.size() == 4, "Attack %d plays four registered poses without walking, jumping or turning" % row)
		await frames(3)
		check(not hero.combat.is_attacking() and hero.get_node("Visual/Sprite").texture.resource_path.ends_with("/hero.png"), "Attack %d returns to the walking sheet after recovery" % row)
	# Pause freezes the animation and menus cancel any pending hit safely.
	hero.position = Vector3(0, 0.1, 3.0); await frames(8)
	var input_start := hero.position
	Input.action_press("sh_right"); Input.action_press("sh_up"); Input.action_press("sh_fire"); Input.action_press("sh_jump")
	await frames(2)
	check(hero.combat.is_attacking() and hero.position.is_equal_approx(input_start), "Simultaneous movement, jump and attack input plants the first wind-up frame")
	check(absf(hero.facing.x) > 0.99 or absf(hero.facing.z) > 0.99, "Diagonal input resolves to one of four attack facings")
	for action in ["sh_right", "sh_up", "sh_fire", "sh_jump"]: Input.action_release(action)
	hero.combat.cancel_action()
	hero.position = Vector3(0, 0.1, 3.0); await frames(8); hero.combat.fire(); await frames(3)
	var elapsed: float = hero.combat.attack_elapsed
	hero.paused = true; await frames(12)
	check(is_equal_approx(hero.combat.attack_elapsed, elapsed), "Pausing freezes the sword animation and pending strike")
	hero.paused = false; hero.prepare_save_menu(); await frames(3)
	check(not hero.combat.is_attacking() and not hero.combat.slash.visible, "Menu preparation clears a pending swing and its effect")
	hero.position = Vector3(4.5, 0.1, 1.8); hero.facing = Vector3.FORWARD; await frames(8)
	var bramble: Node = room.get_node("Thornbound0")
	check(hero.combat.fire(), "Sword starts its directional attack")
	check(bramble.remaining == 2, "Wind-up does not deal damage early")
	await frames(9)
	check(bramble.remaining == 1, "Strike frame damages an in-range target once")
	check(not hero.combat.fire() and bramble.remaining == 1, "Attack cooldown prevents duplicate damage")
	await frames(24); hero.combat.fire(); await frames(10)
	check(not bramble.visible and director.get_flag(&"lost_echoes:bramble_0"), "Destroyed thorns clear collision and persist a progress flag")
	await frames(24)
	hero.position = Vector3(-2.7, 0.1, 1.6); await frames(8)
	check(hero.nearest() == room.get_node("Memory"), "Memory can be reached through normal proximity interaction")
	check(room.get_node("Memory").activate(hero), "Echo interaction grants the ability")
	check(hero.inventory.equipped(&"ability").id == &"le_echo_sight", "New ability uses the existing equipment slot")
	room.get_node("Memory").activate(hero)
	check(hero.inventory.count(&"le_echo_sight") == 1, "Repeated echo interaction cannot duplicate its reward")
	hero.position = Vector3(0, 0.1, 0.1); await frames(8)
	check(hero.equipment.use_ability(), "Equipped Echo Sight responds through the toolkit equipment module")
	await frames(2)
	check(director.get_flag(&"lost_echoes:gate_restored") and room.get_node("Seal/Shape").disabled, "Memory changes the present doorway and removes its collision")
	# Move along the world-space stair axis using camera-relative input, not teleportation.
	var desired := Vector3.FORWARD
	var right := camera.global_basis.x; right.y = 0; right = right.normalized()
	var back := camera.global_basis.z; back.y = 0; back = back.normalized()
	var x := desired.dot(right); var y := desired.dot(back)
	Input.action_press("sh_right" if x > 0 else "sh_left", absf(x))
	Input.action_press("sh_down" if y > 0 else "sh_up", absf(y))
	await frames(190)
	for action in ["sh_left", "sh_right", "sh_up", "sh_down"]: Input.action_release(action)
	await frames(8)
	print("Stair endpoint: ", hero.position, " velocity: ", hero.velocity)
	check(hero.position.z < -5.9 and hero.position.y > 1.4, "Hero walks up the actual stair collision into the open sanctuary")
	hero.position = Vector3(3.8, 0.1, 4.6); await frames(15)
	check(hero.nearest() == room.get_node("MemoryShrine"), "Save object is reachable")
	check(room.get_node("MemoryShrine").activate(hero) and director.saves.menu.is_open, "Save object opens the toolkit slot menu")
	director.saves.menu.close()
	await frames(3)
	var saved: Dictionary = director.saves.save_slot(1, hero, "Chapter 1: A promise in stone", true)
	check(saved.ok, "Save service writes this room and its shared inventory")
	var slot: Dictionary = director.saves.inspect_slot(1)
	check(slot.status == "ready" and slot.data.flags.get("lost_echoes:gate_restored", false), "Slot includes restored-puzzle progress")
	check(slot.data.health.current == 11 and slot.data.inventory.le_moonleaf == 2, "Slot includes current/max health and consumed item count")
	var result: Dictionary = await director.saves.load_slot(1)
	check(result.ok, "Saved courtyard reloads through the toolkit service")
	await frames(12)
	hero = current_scene.get_node("Player")
	check(not hero.jump.is_active(), "Loading clears transient jump animation and momentum")
	check(hero.inventory.count(&"le_moonleaf") == 2 and hero.health.current == 11, "Load does not duplicate starter items or refill health")
	check(current_scene.get_node("Seal/Shape").disabled and not current_scene.get_node("Thornbound0").visible, "Loaded puzzle and cut-thorn state restore their visuals and collisions")
	print("Lost Echoes checks: ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(0 if failures == 0 else 1)

func _dash_checks(hero: PSXAction3DPlayer) -> void:
	var actions := ["sh_up", "sh_right", "sh_down", "sh_left"]
	var directions := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]
	for row in 4:
		hero.cancel_dash(); hero.position = Vector3(0, 0.1, 2.5); await frames(8)
		var origin := Vector2(hero.position.x, hero.position.z)
		Input.action_press(actions[row]); Input.action_press("sh_run")
		var start_frames := {}; var loop_frames := {}; var start_planted := true; var rows_correct := true
		for frame in 34:
			await frames(1)
			var sprite: Sprite3D = hero.get_node("Visual/Sprite")
			if hero.dash.state == 1:
				start_frames[sprite.frame % 4] = true
				start_planted = start_planted and Vector2(hero.position.x, hero.position.z).distance_to(origin) < 0.001
				rows_correct = rows_correct and int(sprite.frame / 4) == row and sprite.texture.resource_path.ends_with("hero-dash-start.png")
			elif hero.dash.state == 2:
				loop_frames[sprite.frame % 4] = int(loop_frames.get(sprite.frame % 4, 0)) + 1
				rows_correct = rows_correct and int(sprite.frame / 4) == row and sprite.texture.resource_path.ends_with("hero-dash-loop.png")
		check(start_planted and start_frames.size() == 4, "Dash %d winds up through four planted frames" % row)
		check(loop_frames.size() == 4 and int(loop_frames.get(0, 0)) > 4 and rows_correct, "Dash %d loops the four correct facing poses" % row)
		check(hero.dash.state == 2 and is_equal_approx(hero.dash.current_speed, hero.profile.walk_speed * hero.profile.run_multiplier), "Dash %d uses PlayerManager's configured run speed" % row)
		Input.action_release(actions[row]); Input.action_release("sh_run")
		var stop_frames := {}; var last_speed: float = hero.dash.current_speed; var slows := true
		for frame in 22:
			await frames(1)
			if hero.dash.state == 3:
				stop_frames[hero.get_node("Visual/Sprite").frame % 4] = true
				slows = slows and hero.dash.current_speed <= last_speed and hero.facing.is_equal_approx(directions[row])
				last_speed = hero.dash.current_speed
		check(stop_frames.size() == 4 and slows, "Dash %d skids through four stop poses with decreasing speed and fixed facing" % row)
		check(hero.dash.state == 0 and Vector2(hero.velocity.x, hero.velocity.z).length() < 0.001 and hero.get_node("Visual/Sprite").texture.resource_path.ends_with("/hero.png"), "Dash %d finishes at rest on the idle sheet" % row)
	# Cancel an incomplete wind-up without a burst or unnecessary skid.
	hero.position = Vector3(0, 0.1, 3); await frames(8)
	Input.action_press("sh_right"); Input.action_press("sh_run"); await frames(4)
	Input.action_release("sh_right"); Input.action_release("sh_run"); await frames(3)
	check(hero.dash.state == 0 and hero.dash.current_speed == 0, "Early release cancels wind-up cleanly")
	# Pause freezes the timer; attacks cannot interrupt a committed dash.
	Input.action_press("sh_right"); Input.action_press("sh_run"); await frames(20)
	var dash_time: float = hero.dash.elapsed; var paused_at := hero.position
	hero.paused = true; await frames(10)
	check(is_equal_approx(hero.dash.elapsed, dash_time) and hero.position.is_equal_approx(paused_at), "Pause freezes dash timing and position")
	hero.paused = false
	check(not hero.combat.fire() and hero.dash.state == 2, "Sword attack is rejected during a committed dash")
	await frames(8)
	check(not hero.combat.is_attacking() and hero.position.distance_to(paused_at) > 0.2, "Rejected attack leaves the run moving normally")
	Input.action_release("sh_right"); Input.action_release("sh_run"); await frames(24)
	# Menu cancellation, collision, and held-input restart protection.
	hero.position = Vector3(0, 0.1, 3); await frames(8)
	Input.action_press("sh_down"); Input.action_press("sh_run"); await frames(20)
	hero.prepare_save_menu(); Input.action_release("sh_down"); Input.action_release("sh_run"); await frames(3)
	check(hero.dash.state == 0 and hero.dash.current_speed == 0, "Inventory/save preparation cancels dash state and momentum")
	hero.position = Vector3(0, 0.1, 7.2); await frames(8)
	Input.action_press("sh_down"); Input.action_press("sh_run"); await frames(65)
	check(hero.position.z < 8.1 and hero.dash.blocked and hero.dash.state == 0, "A wall stops the dash without penetration or repeated wind-ups")
	Input.action_release("sh_down"); Input.action_release("sh_run"); await frames(3)
	check(not hero.dash.blocked, "Releasing dash clears wall restart protection")
	hero.cancel_dash(); hero.position = Vector3(0, 0.1, 3); await frames(8)
	await _commitment_checks(hero)

func _jump_checks(hero: PSXAction3DPlayer) -> void:
	# Standing jumps cover every facing, every phase and real contact timing.
	for row in 4:
		hero.jump.cancel(); hero.cancel_dash(); hero.position = Vector3(0, 0.1, 3); await frames(10)
		hero.facing = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][row]
		var origin := hero.position
		Input.action_press("sh_jump")
		var seen := {}; var poses := {}; var correct := true; var planted := true; var highest := origin.y
		for frame in 85:
			await frames(1)
			var state: int = hero.jump.state
			if state == 0: continue
			seen[state] = true
			var sprite: Sprite3D = hero.get_node("Visual/Sprite")
			poses["%d:%d" % [state, sprite.frame % 4]] = true
			correct = correct and int(sprite.frame / 4) == row and sprite.texture.resource_path.ends_with("hero-jump-%s.png" % ["", "start", "up", "down", "land"][state])
			if state == 2: correct = correct and hero.velocity.y > 0.0
			if state == 3: correct = correct and hero.velocity.y <= 0.0 and not hero.is_on_floor()
			if state == 4: correct = correct and hero.is_on_floor()
			planted = planted and Vector2(hero.position.x - origin.x, hero.position.z - origin.z).length() < 0.001
			highest = maxf(highest, hero.position.y)
		check(seen.size() == 4 and correct, "Jump %d selects Start/Up/Down/Land sheets in sync with physics and facing" % row)
		check(poses.size() == 16, "Jump %d displays all four poses in each phase" % row)
		check(planted and highest - origin.y > 0.6, "Standing jump %d rises vertically to the configured height" % row)
		check(not hero.jump.is_active() and hero.is_on_floor(), "Holding jump %d cannot automatically bounce after landing" % row)
		Input.action_release("sh_jump"); await frames(3)
	# Walking and running carry their respective speed even if input changes in flight.
	for running in [false, true]:
		hero.position = Vector3(-3, 0.1, 3); await frames(10)
		Input.action_press("sh_right")
		if running: Input.action_press("sh_run")
		await frames(16 if running else 3)
		Input.action_press("sh_jump"); await frames(3)
		var speed: float = hero.profile.walk_speed * (hero.profile.run_multiplier if running else 1.0)
		check(hero.jump.state == 1 and is_equal_approx(hero.jump.momentum.x, speed), "%s jump captures its movement speed during takeoff" % ("Running" if running else "Walking"))
		Input.action_release("sh_right"); Input.action_release("sh_run"); Input.action_release("sh_jump")
		Input.action_press("sh_left"); Input.action_press("sh_fire")
		var before := hero.position; var locked := true; var blocked := true
		# Sample before the faster jump reaches the courtyard rubble on the right.
		for frame in 32:
			await frames(1)
			locked = locked and hero.facing.is_equal_approx(Vector3.RIGHT) and hero.position.x >= before.x and absf(hero.position.z - before.z) < 0.001
			blocked = blocked and not hero.combat.fire() and not hero.combat.is_attacking()
		check(locked and hero.position.x - before.x > speed * 0.3, "%s jump retains forward momentum despite reverse input" % ("Running" if running else "Walking"))
		check(blocked, "Sword cannot interrupt takeoff, flight or landing")
		for action in ["sh_left", "sh_fire"]: Input.action_release(action)
		await frames(30)
		check(not hero.jump.is_active() and hero.is_on_floor(), "Moving jump finishes with grounded landing recovery")
	# Inventory and pause freeze the same airborne state, then resume its vertical motion.
	hero.position = Vector3(0, 0.1, 3); await frames(10)
	Input.action_press("sh_jump"); await frames(18); Input.action_release("sh_jump")
	var position_before := hero.position; var time_before: float = hero.jump.elapsed; var speed_before: float = hero.jump.vertical_speed
	hero.paused = true; await frames(10)
	check(hero.position.is_equal_approx(position_before) and is_equal_approx(hero.jump.elapsed, time_before), "Pause freezes airborne position and animation")
	hero.paused = false
	var event := InputEventAction.new(); event.action = &"sh_inventory"; event.pressed = true
	current_scene.get_node("InventoryUI")._input(event); await frames(10)
	check(hero.position.is_equal_approx(position_before) and is_equal_approx(hero.jump.vertical_speed, speed_before), "Inventory preserves vertical jump momentum while frozen")
	current_scene.get_node("InventoryUI")._input(event); await frames(4)
	check(hero.jump.is_active() and hero.position.y > position_before.y, "Closing inventory resumes the same jump")
	check(hero.ground_shadow != null and hero.ground_shadow.global_position.y < hero.global_position.y - 0.3, "Jump shadow stays on the floor beneath the airborne heroine")
	await frames(70)
	# A real low ceiling clips ascent into Down rather than continuing the Up animation.
	var ceiling := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(2, 0.1, 2); shape.shape = box; ceiling.add_child(shape); current_scene.add_child(ceiling)
	ceiling.position = Vector3(0, 1.6, 3)
	Input.action_press("sh_jump"); var hit_ceiling := false
	for frame in 30:
		await frames(1)
		if hero.is_on_ceiling(): hit_ceiling = hero.jump.state == 3
	check(hit_ceiling, "Hitting a ceiling immediately switches ascent to the falling state")
	Input.action_release("sh_jump"); ceiling.queue_free(); await frames(40)
	Input.action_press("sh_right"); var move_from := hero.position; await frames(5); Input.action_release("sh_right")
	check(hero.position.x > move_from.x and not hero.jump.is_active(), "Walking control returns after landing")
	hero.jump.cancel(); hero.cancel_dash(); hero.position = Vector3(0, 0.1, 3); await frames(10)
func _commitment_checks(hero: PSXAction3DPlayer) -> void:
	hero.position = Vector3(0, 0.1, 2); await frames(8)
	Input.action_press("sh_run"); Input.action_press("sh_right"); await frames(3)
	Input.action_release("sh_right"); Input.action_press("sh_up"); await frames(3)
	check(hero.dash.state == 1 and hero.dash.direction.is_equal_approx(Vector3.RIGHT) and hero.facing.is_equal_approx(Vector3.RIGHT), "Changing input during wind-up cannot redirect the run")
	check(not hero.combat.fire(), "Attack is blocked during wind-up")
	await frames(12)
	Input.action_release("sh_up"); Input.action_press("sh_left")
	var before := hero.position
	await frames(6)
	check(hero.dash.state == 2 and hero.position.x > before.x and is_equal_approx(hero.position.z, before.z) and hero.facing.is_equal_approx(Vector3.RIGHT), "Perpendicular and reverse input cannot steer a committed run")
	Input.action_press("sh_fire"); await frames(3)
	check(not hero.combat.is_attacking() and hero.dash.state == 2, "Primary attack input cannot cancel a run")
	Input.action_release("sh_left"); Input.action_release("sh_run"); await frames(3)
	check(hero.dash.state == 3 and not hero.combat.fire(), "Attack remains blocked through skid-stop")
	Input.action_press("sh_up"); await frames(5)
	check(hero.dash.state == 3 and hero.facing.is_equal_approx(Vector3.RIGHT), "Skid keeps the committed facing despite new directional input")
	Input.action_release("sh_up"); await frames(15)
	check(hero.dash.state == 0 and not hero.combat.is_attacking(), "Holding attack during a run does not queue a swing after stopping")
	# Leave the save stone's context-action radius before testing a fresh sword press.
	hero.position = Vector3(0, 0.1, 3)
	Input.action_release("sh_fire"); await frames(8)
	Input.action_press("sh_fire"); await frames(2)
	check(hero.combat.is_attacking(), "A fresh attack press works once the skid has finished")
	Input.action_release("sh_fire"); await frames(30)
	Input.action_press("sh_up"); await frames(3); Input.action_release("sh_up")
	check(hero.facing.is_equal_approx(Vector3.FORWARD), "Normal direction changes return after the run finishes")
	hero.cancel_dash(); hero.position = Vector3(0, 0.1, 3); await frames(8)
