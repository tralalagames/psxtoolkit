extends SceneTree

const SCENE := "res://examples/roam_platformer/isle.tscn"
const BUILDER = preload("res://addons/psx_toolkit/editor/game_builder.gd")
var hero: CharacterBody3D
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(value: bool, detail: String) -> void:
	checks += 1
	if not value: failures += 1
	print("PASS " if value else "FAIL ", detail)

func frames(count: int) -> void:
	for i in count: await physics_frame

func steer(move: Vector3) -> void:
	var forward := Vector3(sin(hero.cameras.yaw), 0, cos(hero.cameras.yaw))
	var side := move.dot(forward.cross(Vector3.UP))
	var along := move.dot(forward)
	for row in [["sh_left",-side],["sh_right",side],["sh_up",along],["sh_down",-along]]:
		if row[1] > 0.04: Input.action_press(row[0],minf(row[1],1))
		else: Input.action_release(row[0])

func travel(at: Vector3, jump := false, again := false) -> bool:
	Input.action_press("sh_run")
	if jump: Input.action_press("sh_jump")
	for tick in 200:
		var offset := (at - hero.position).slide(Vector3.UP)
		if offset.length() > 0.27: steer(offset.normalized() * minf(1,offset.length()))
		else: steer(Vector3.ZERO)
		if again and tick == 16: Input.action_release("sh_jump")
		if again and tick == 19: Input.action_press("sh_jump")
		await physics_frame
		if tick > 4 and offset.length() < 0.48 and absf(at.y - hero.position.y) < 0.30 and hero.is_on_floor(): break
	steer(Vector3.ZERO)
	Input.action_release("sh_run")
	Input.action_release("sh_jump")
	await frames(4)
	return hero.position.distance_to(at) < 1.0 and hero.is_on_floor()

func button(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func run() -> void:
	var psx := root.get_node("PSX")
	psx.saves.storage_root = "res://.godot/bellwind-slots-" + str(Time.get_ticks_usec())
	change_scene_to_file(SCENE)
	await scene_changed
	hero = current_scene.get_node("Player")
	await frames(9)
	check(hero.is_on_floor() and root.get_camera_3d() != null, "Squirrel spawns on solid meadow with a live orbit camera")
	var yaw: float = hero.cameras.yaw
	Input.action_press("sh_look_right")
	await frames(15)
	Input.action_release("sh_look_right")
	check(absf(hero.cameras.yaw-yaw) > 0.15, "Orbit responds independently of movement")
	button("sh_view")
	check(absf(angle_difference(yaw,hero.cameras.yaw)) < 0.05, "Recenter returns camera behind the squirrel")
	Input.action_press("sh_jump")
	await frames(19)
	Input.action_release("sh_jump")
	await frames(3)
	var first := hero.position.y
	Input.action_press("sh_jump")
	await frames(19)
	check(hero.position.y > first+0.8 and not hero.air_jump, "A second press gains height and spends the air jump")
	var airborne := hero.position
	var momentum := hero.velocity
	button("sh_pause")
	await frames(8)
	check(airborne.is_equal_approx(hero.position) and momentum.is_equal_approx(hero.velocity), "Pause holds the player's midair position and momentum")
	button("sh_pause")
	await frames(15)
	check(hero.gliding and hero.velocity.y >= -hero.profile.glide_fall_speed-0.01, "Holding jump on descent opens the glide")
	Input.action_release("sh_jump")
	await frames(80)
	await travel(Vector3(-2.5,0,3.9))
	var seeds: int = hero.inventory.count(&"sun_seed")
	Input.action_press("bw_spin")
	await frames(2)
	Input.action_release("bw_spin")
	check(hero.inventory.count(&"sun_seed") == seeds+4, "Spin opens seed crate")
	await travel(Vector3(-6.5,0,1.7))
	check(hero.inventory.count(&"sun_seed") > seeds+4, "Walking the west trail collects loose seeds")
	check(await travel(Vector3(-9.8,1.1,1.7),true), "Jump onto the west step")
	check(await travel(Vector3(-13.2,2.55,-0.9),true), "Jump onto the high shelf")
	check(await travel(Vector3(-16.6,4.0,-4.7),true), "Jump to the bluff bell")
	check(hero.inventory.count(&"wind_bell")==1, "Bluff bell collected")
	check(await travel(Vector3(-10,0.9,-14.5),true), "Glide from bluff to garden across the void")
	check(hero.inventory.count(&"wind_bell")==2, "Garden bell collected")
	check(await travel(Vector3(-2.5,0,-5.3),true,true), "Air jump and glide back to the meadow")
	await travel(Vector3(0,0,-2.45))
	button("sh_interact")
	check(psx.get_flag(&"bellwind:mill_awake") and hero.inventory.count(&"meadow_sprite")==0 and psx.player_locked, "Two exploration bells complete the mill without capture")
	button("sh_pause")
	check(not psx.player_locked, "Continue exploring after the mill wakes up")
	await travel(Vector3(7.5,0,0))
	var ferry := current_scene.get_node("Course/Ferry")
	for i in 480:
		if ferry.position.x < 10.12: break
		await physics_frame
	check(await travel(Vector3(10.0,0.22,0),true), "Board moving ferry from meadow")
	var boarding := hero.position.x
	await frames(150)
	check(hero.position.x > boarding+3 and hero.is_on_floor(), "Ferry carries an idle rider across the gap")
	check(await travel(Vector3(20,0.9,0),true,true), "Jump ashore on the third route")
	check(hero.inventory.count(&"wind_bell")==3, "Optional ferry bell remains collectible after completion")
	hero.position = Vector3(20,-12,3)
	await frames(12)
	check(hero.position.distance_to(hero.checkpoint)<0.25 and hero.inventory.count(&"wind_bell")==3, "Falls return to safe ground and preserve discoveries")
	var sprite := current_scene.get_node("Course/MeadowSprite")
	var previous: Vector3 = sprite.position
	await frames(15)
	check(sprite.position.distance_to(previous)>0.1, "Optional sprite patrols the meadow")
	for i in 180:
		var offset: Vector3 = sprite.position - hero.position
		steer(offset.slide(Vector3.UP).normalized())
		Input.action_press("sh_run")
		if offset.length()<1.6 and i % 24 < 6: Input.action_press("bw_net")
		else: Input.action_release("bw_net")
		await physics_frame
		if not sprite.visible: break
	Input.action_release("bw_net")
	steer(Vector3.ZERO)
	Input.action_release("sh_run")
	check(hero.inventory.count(&"meadow_sprite")==1, "Catch a moving sprite with the net")
	await travel(Vector3(2,0,5))
	var saved: Dictionary = psx.saves.save_slot(1,hero,"Bellwind")
	check(saved.ok, "Trail progress saves")
	var loaded: Dictionary = await psx.saves.load_slot(1)
	await frames(6)
	hero = current_scene.get_node("Player")
	check(loaded.ok and psx.get_flag(&"bellwind:mill_awake") and hero.inventory.count(&"wind_bell")==3 and hero.inventory.count(&"meadow_sprite")==1 and not current_scene.get_node("Course/GardenBell").visible and not current_scene.get_node("Course/MeadowSprite").visible, "Load restores bells, completed mill and captured sprite")
	var folder := "res://.godot/bellwind-game-" + str(Time.get_ticks_usec())
	for sample in [false,true]:
		var path := folder + ("/example" if sample else "/blank")
		var result := BUILDER.create_game("Meadow","roam_platformer",path,{"examples":sample,"capture":false})
		check(result.error == OK,"Wizard creates " + path.get_file())
		if result.error != OK: continue
		change_scene_to_file(result.entry)
		await scene_changed
		await frames(5)
		hero = current_scene.get_node("Player")
		check(hero.is_on_floor() and current_scene.has_node("Course")==sample and current_scene.has_node("PlayerManager"),"Playable starter contains requested course and manager")
		check(not hero.rules.capture_enabled and (not sample or not current_scene.get_node("Course/MeadowSprite").visible),"Capture can be disabled independently")
		if sample:
			hero.rules.double_jump = false
			hero.rules.glide = false
			Input.action_press("sh_jump")
			await frames(18)
			Input.action_release("sh_jump")
			await frames(4)
			var takeoff: float = hero.velocity.y
			Input.action_press("sh_jump")
			await frames(10)
			check(hero.velocity.y < takeoff and not hero.air_jump and not hero.gliding,"Single-jump configuration runs without the optional air moves")
			Input.action_release("sh_jump")
		check(BUILDER.add_room(result.game).error == OK,"Add room creates cleared free-roaming room")
	# Let the last jump sound finish on the audio clock, including in fixed-FPS tests.
	var audio_deadline := Time.get_ticks_msec() + 400
	while hero.jump_voice.playing and Time.get_ticks_msec() < audio_deadline: await process_frame
	print("Bellwind checks: %d passed, %d failed" % [checks-failures,failures])
	quit(0 if failures==0 else 1)
