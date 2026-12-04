extends SceneTree

var failures := 0
var hero: PSXActionRPGPlayer
var scene: Node3D

func _initialize() -> void:
	run.call_deferred()

func frames(count: int) -> void:
	for i in count: await physics_frame

func check(ok: bool, description: String) -> void:
	print("PASS " if ok else "FAIL ", description)
	if not ok: failures += 1

func press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func in_frame() -> bool:
	var camera := root.get_camera_3d()
	var size := root.get_visible_rect().size
	for actor in [hero, scene.get_node("Prone"), scene.get_node("Supine")]:
		if actor != hero and actor.current == 0: continue
		for height in [0.05, 1.85]:
			var point: Vector3 = actor.global_position + Vector3.UP * height
			var uv := camera.unproject_position(point) / size
			if camera.is_position_behind(point) or not Rect2(.03,.10,.94,.82).has_point(uv): return false
	return true

func capture(name_: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/forecourt-" + name_ + ".png")

func run() -> void:
	var psx := root.get_node("PSX")
	psx.saves.storage_root = "res://.godot/forecourt-test-" + str(Time.get_ticks_usec())
	change_scene_to_file("res://examples/action_rpg/headquarters/forecourt.tscn")
	await scene_changed
	await frames(3)
	scene = current_scene
	hero = scene.get_node("Player")
	var a := scene.get_node("Prone")
	var b := scene.get_node("Supine")
	var exit := scene.get_node("RelayPassage")
	check(a.motion.current_animation == "RiseProne" and b.motion.current_animation == "RiseSupine", "Distinct ground starts")
	await capture("entry")
	check(not exit.activate(hero) and in_frame(), "Closed passage and both ground positions in frame")
	hero.message.emit("The bodies by the crossing are moving.")
	await frames(218)
	check(a.state == a.State.APPROACH and b.state == b.State.APPROACH and hero.target != null, "Both rigs rise and become targetable")
	var camera := root.get_camera_3d()
	var close_size := absf(camera.unproject_position(hero.position).y - camera.unproject_position(hero.position + Vector3.UP * 1.72).y) / root.get_visible_rect().size.y
	print("Keiko screen height ", close_size)
	check(close_size > .28 and in_frame(), "Close hero framing includes the other fighter")
	await capture("fight")
	hero.position = a.position + Vector3(0,0,.91)
	for i in 60:
		if a.state == a.State.STRIKE: break
		await frames(1)
	var hp := hero.health.current
	await frames(45)
	var rig: Skeleton3D = a.find_children("*", "Skeleton3D", true, false)[0]
	var left := rig.to_global(rig.get_bone_global_pose(rig.find_bone("L_Hand")).origin)
	var right := rig.to_global(rig.get_bone_global_pose(rig.find_bone("R_Hand")).origin)
	check(left.distance_to(right) > .33, "Hands stay separated through slash contact")
	await capture("slash")
	await frames(8)
	check(hero.health.current < hp, "A committed close slash connects")
	# Wait for another wind-up, then step out before its contact frame.
	for i in 220:
		await frames(1)
		if a.state == a.State.STRIKE and a.motion.current_animation_position < .25: break
	check(a.state == a.State.STRIKE and a.impact_pending, "Second strike telegraphs before damage")
	var before_dodge := hero.health.current
	hero.position = Vector3(-4.8,.02,2.71)
	var camera_start := camera.position
	await frames(80)
	check(hero.health.current == before_dodge, "Moving clear of the hand sweep avoids damage")
	check(camera.position.distance_to(camera_start) > .6 and in_frame(), "Camera follows at the edge and fits both threats")
	Input.action_press("sh_fire")
	await frames(3)
	Input.action_release("sh_fire")
	check(hero.combat.rounds == 7 and (a.current < a.maximum_health or b.current < b.maximum_health), "Live auto-aim spends a round and the shot lands")
	var struck: Node = a if a.jolt.time_left > 0 else b
	check(struck.jolt.chest >= 0 and struck.jolt.time_left > 0 and struck.motion.current_animation in [&"Stumble", &"Reach", &"Slash"], "A shot jolts the upper spine over the ongoing motion")
	var muzzle := hero.visual.get_node("Sidearm/Recoil/Muzzle/Flash") as Node3D
	check(muzzle.is_visible_in_tree() and not hero.combat.beam.visible and struck.has_node("HitSpark"), "Live shot flashes at the recoiling muzzle and sparks on the enemy")
	await capture("masamune")
	await frames(12)
	check(struck.jolt.time_left <= 0 and not muzzle.visible and not struck.has_node("HitSpark"), "Torso settles and both shot effects clear")
	hero.charge = 99
	press(&"ar_command")
	check(not hero.choosing, "Partial magazine still requires a full meter")
	hero.charge = 100
	press(&"ar_command")
	press(&"sh_up")
	var frozen: float = a.motion.current_animation_position
	await frames(12)
	check(hero.choosing and is_equal_approx(a.motion.current_animation_position, frozen), "Command selection freezes animated enemies")
	press(&"sh_interact")
	check(hero.combat.rounds == 7 and hero.charge == 0 and not hero.choosing, "Reload spends the command charge on confirmation")
	await frames(3)
	Input.action_press("sh_right")
	Input.action_press("sh_run")
	Input.action_press("sh_fire")
	await frames(23)
	check(hero.moving and absf(hero.get_real_velocity().slide(Vector3.UP).length() - hero.profile.walk_speed) < .08, "Holding Run during reload gives walking speed")
	check(hero.visual.get_node("ReleasedMagazine").visible and not hero.combat.fire() and hero.combat.rounds == 7, "The released magazine falls while the weapon stays disabled")
	await capture("reload-release")
	Input.action_release("sh_right")
	Input.action_release("sh_run")
	Input.action_release("sh_fire")
	await frames(23)
	check(not hero.moving and hero.visual.get_node("FreshMagazine").visible and hero.combat.rounds == 7, "Standing reload draws the spare at the pouch")
	await capture("reload-pouch")
	await frames(24)
	check(hero.visual.get_node("FreshMagazine").visible and hero.combat.reload_left > 0, "Fresh magazine approaches the grip before firing unlocks")
	await capture("reload-insert")
	await frames(31)
	check(hero.combat.rounds == 8 and hero.combat.reload_left == 0 and not hero.visual.get_node("FreshMagazine").visible, "One missing round is topped up when the animation ends")
	hero.charge = 100
	press(&"ar_command")
	press(&"sh_up")
	press(&"sh_interact")
	check(hero.choosing and hero.charge == 100, "Full magazine rejects reload without spending charge")
	press(&"ui_cancel")
	await frames(3)
	Input.action_press("sh_fire")
	Input.action_press("sh_right")
	await frames(95)
	Input.action_release("sh_right")
	await frames(101)
	check(hero.combat.rounds == 0 and not hero.dead, "Running fire drains exactly one magazine")
	var remaining: int = a.current + b.current
	await frames(25)
	Input.action_release("sh_fire")
	check(remaining == a.current + b.current, "Empty trigger deals no damage")
	hero.charge = 99
	await frames(9)
	press(&"ar_command")
	check(hero.choosing and hero.selected_command == hero.Command.RELOAD, "Empty magazine can regain charge and selects Reload")
	press(&"sh_interact")
	await frames(3)
	Input.action_press("sh_fire")
	await frames(300)
	Input.action_release("sh_fire")
	check(a.current == 0 and b.current == 0 and scene.secured, "Two turned defeated by live gunfire across magazines")
	await frames(160)
	check(a.visible and b.visible and not a.motion.is_playing() and not b.motion.is_playing(), "Both corpses hold their death pose")
	await capture("cleared")
	var ammo: int = hero.combat.rounds
	var meter := hero.charge
	check(exit.activate(hero), "Clear opens the relay passage")
	await scene_changed
	await frames(35)
	hero = current_scene.get_node("Player")
	check(current_scene.scene_file_path.ends_with("relay.tscn") and hero.combat.rounds == ammo and hero.charge >= meter, "Relay continuation carries magazine and meter state")
	print("Forecourt failures: ", failures)
	quit(1 if failures else 0)
