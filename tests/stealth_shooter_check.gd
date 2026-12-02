extends SceneTree

const BUILDER = preload("res://addons/psx_toolkit/editor/game_builder.gd")
const DEPOT := "res://examples/stealth_shooter/depot.tscn"
var failures := 0
var checks := 0
var actor
var mission
var psx

func _initialize() -> void: run.call_deferred()

func frames(count: int) -> void:
	for i in count: await physics_frame

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", description)

func walk_to(point: Vector2) -> bool:
	var actions := ["sh_left","sh_right","sh_up","sh_down"]
	for i in 800:
		var offset := point - Vector2(actor.position.x,actor.position.z)
		if offset.length() < 0.16:
			for action in actions: Input.action_release(action)
			await frames(2)
			return true
		var axis := offset.normalized()
		for j in actions.size():
			var strength: float = [-axis.x,axis.x,-axis.y,axis.y][j]
			if strength > 0.015: Input.action_press(actions[j],strength)
			else: Input.action_release(actions[j])
		await physics_frame
	for action in actions: Input.action_release(action)
	printerr("Route stopped at ",actor.position," heading to ",point)
	return false

func interact() -> void:
	var event := InputEventAction.new()
	event.action = &"sh_interact"
	event.pressed = true
	Input.parse_input_event(event)
	await frames(2)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await frames(2)

func run() -> void:
	psx = root.get_node("PSX")
	psx.saves.storage_root = "user://night-check-" + str(Time.get_ticks_usec())
	change_scene_to_file(DEPOT)
	await scene_changed
	await frames(5)
	actor = current_scene.get_node("Player")
	mission = current_scene.get_node("Mission")
	check(actor.combat.weapon() != null, "Pulse caster equipped at spawn")
	check(not mission.get_node("Departure").activate(actor), "Extraction requires the reel")
	Input.action_press("ns_crouch")
	await frames(2)
	Input.action_release("ns_crouch")
	check(actor.crouched and actor.hull.shape.size.y < 1 and actor.movement_speed() < actor.profile.walk_speed, "Crouch changes collision and speed")
	for point in [Vector2(-10,13),Vector2(-10,4)]:
		check(await walk_to(point), "Reach the relay via the west aisle")
	await interact()
	check(psx.get_flag(&"night:relay"), "Relay raises the shutter")
	for point in [Vector2(-9,-1.6),Vector2(0,-1.6),Vector2(0,-5),Vector2(8.5,-5),Vector2(8.5,-12)]:
		check(await walk_to(point), "Walk through the shutter into archives")
	await interact()
	check(actor.inventory.count(&"signal_reel") == 1, "Recover the mission item")
	for point in [Vector2(8.5,-14.5),Vector2(-7,-14.5)]:
		check(await walk_to(point), "Walk to the departure tram")
	await interact()
	check(psx.get_flag(&"night:extracted") and current_scene.get_node("HUD").result_open, "Extraction presents a result")
	check(not psx.get_flag(&"night:alarm"), "Complete a ghost run with both patrols live")
	var result := BUILDER.create_game("Dispatch Test","stealth_shooter","res://.godot/night-test-" + str(Time.get_ticks_usec()),{"examples":true})
	check(result.error == OK,"Wizard builds the playable mission")
	change_scene_to_file(result.entry)
	await scene_changed
	psx.player_locked = false
	await frames(6)
	actor = current_scene.get_node("Player")
	mission = current_scene.get_node("Mission")
	check(not psx.get_flag(&"night:extracted"),"Wizard game starts with independent progress")
	var drone = mission.get_node("ConcourseEye")
	actor.position = Vector3(-3,0.02,8)
	Input.action_press("sh_fire")
	await frames(2)
	Input.action_release("sh_fire")
	check(drone.listening > 0 and not drone.engaged,"A nearby pulse draws attention before a full alarm")
	drone.listening = 0
	drone.suspicion = 0
	drone.rotation.y = PI/2
	actor.position = Vector3(1.7,0.02,3)
	await frames(115)
	check(drone.engaged and psx.get_flag(&"night:alarm"),"Visible player raises the alarm")
	await frames(120)
	check(actor.health.current < actor.health.maximum,"Alerted patrol fires working projectiles")
	actor.position = Vector3(-10,0.02,12)
	await frames(225)
	check(not drone.engaged and drone.suspicion <= 0,"Breaking sight clears the alert")
	actor.position = Vector3(4,0.02,11)
	drone.position = Vector3(4,0,6)
	drone.rotation.y = 0
	check(not drone.sees(actor),"Luggage blocks the scan")
	drone.position = Vector3(0,0,6)
	actor.position = Vector3(0,0.02,12)
	drone.set_physics_process(false)
	actor.cameras.yaw = PI
	actor.cameras.pitch = -0.052
	Input.action_press("sh_aim")
	await frames(30)
	check(actor.cameras.focus_target == drone,"Focus assists an unobstructed target")
	Input.action_press("sh_fire")
	await frames(55)
	Input.action_release("sh_fire")
	Input.action_release("sh_aim")
	await frames(4)
	check(drone.current == 0,"Reticle-aligned pulses disable the drone")
	actor.set_crouched(true)
	var saved: Dictionary = psx.saves.save_slot(1,actor,"Depot")
	check(saved.get("ok",false),"Crouched state and disabled patrol can be saved: " + str(saved.get("error","")))
	if saved.get("ok",false):
		var loaded: Dictionary = await psx.saves.load_slot(1)
		await frames(3)
		actor = current_scene.get_node("Player")
		mission = current_scene.get_node("Mission")
		check(loaded.get("ok",false) and actor.crouched and mission.get_node("ConcourseEye").current == 0,"Save restores stance and disabled patrol")
	check(mission.get_node("Relay").activate(actor) and mission.get_node("Reel").activate(actor),"Retrieve the reel after an alarm")
	actor.receive_hit(actor.health.maximum)
	var retry_menu = current_scene.get_node("HUD")
	check(actor.dead and retry_menu.panel.visible,"Defeat offers a retry")
	retry_menu.content.get_child(2).pressed.emit()
	await scene_changed
	await frames(4)
	actor = current_scene.get_node("Player")
	mission = current_scene.get_node("Mission")
	check(not actor.dead and actor.health.current > 0 and actor.inventory.count(&"signal_reel") == 1,"Entrance retry preserves the recovered reel")
	check(mission.get_node("Departure").activate(actor),"Alerted mission can still be completed")
	var added := BUILDER.add_room(result.game)
	var blank: Node = load(added.path).instantiate()
	check(not blank.has_node("Mission") and blank.has_node("Player") and blank.has_node("Cameras"),"Additional room has a clean playable framework")
	blank.free()
	for voice in current_scene.voices.values(): voice.stop()
	# Fixed-FPS tests advance faster than the audio driver releases its last buffers.
	var released_at := Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < released_at: await process_frame
	print("Night Signal checks: ",checks,", failures: ",failures)
	quit(1 if failures else 0)
