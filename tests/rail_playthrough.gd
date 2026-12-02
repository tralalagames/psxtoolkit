extends SceneTree
var psx: Node
var hero: PSXRailPlayer
var checks := 0
var failures := 0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX")
	var world := load("res://examples/platformer_3d/world.tres") as PSXStageWorld
	for id in [&"windway", &"spiral", &"garden"]:
		if id == &"garden": psx.set_flag(world.flag(&"windway", "secret"), true)
		if not await psx.stages.enter(world, id):
			_check(false, "Stage entry failed: " + str(id))
			quit(1)
			return
		_bind()
		var scene := current_scene
		var greatest := 0.0
		var died := false
		var jumped := false
		psx.item_presentation_started.connect(_accept, CONNECT_ONE_SHOT) if id == &"garden" else null
		for frame in 1100:
			if psx.stages.busy or current_scene != scene: break
			var progress := hero.movement.progress
			greatest = maxf(greatest, progress)
			if hero.dead and not died: print("Death at ", id, " ", hero.position, " frame ", frame)
			died = died or hero.dead
			var jump: bool = hero.is_on_floor() and ((progress > 7.7 and progress < 9) or (progress > 24.5 and progress < 26) or (id == &"windway" and progress > 18.4 and progress < 19.5))
			if hero.is_on_floor():
				for enemy in get_nodes_in_group("rail_enemy"):
					if not enemy.dead and enemy.progress > progress and enemy.progress - progress < 1.8: jump = true
			jumped = jumped or jump
			await physics_frame
			hero.step(1.0 / 60.0, {"move": 1.0, "run": true, "jump": jump})
		while psx.stages.busy: await process_frame
		_check(current_scene != scene and psx.get_flag(world.flag(id)), "Physical route traversal reaches " + str(id) + " goal (furthest %.2f)" % greatest)
		_check(not died and (jumped or id == &"garden"), "Stage traversal completes without respawning")
	# Land on the secret ledge, interact through its actual overlapping trigger.
	await psx.stages.enter(world, &"windway")
	_bind()
	hero.position = hero.rail.point(18) + Vector3.UP * 0.02
	hero.after_spawn()
	for frame in 6: await _step({})
	for frame in 30: await _step({"move": 1.0, "jump": frame == 0})
	for frame in 20: await _step({})
	_check(hero.is_on_floor() and hero.position.y > 1.05, "Jump physically lands on the raised secret-exit ledge")
	var secret: PSXRailMarker
	for marker in get_nodes_in_group("rail_marker"):
		if marker.kind == PSXRailMarker.Kind.SECRET: secret = marker
	var event := InputEventAction.new()
	event.action = &"pf_interact"
	event.pressed = true
	secret._unhandled_input(event)
	while psx.stages.busy: await process_frame
	_check(current_scene.map_mode and psx.get_flag(world.flag(&"windway", "secret")), "Actual secret interaction returns to map and unlocks its stage")
	print("3D traversal checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)
func _accept(_item) -> void: psx.item_presentation.accept()
func _bind() -> void:
	hero = current_scene.get_node("Player")
	hero.set_physics_process(false)
	hero.release_required = false
func _step(frame: Dictionary) -> void:
	await physics_frame
	hero.step(1.0 / 60, frame)
func _check(value: bool, description: String) -> void:
	checks += 1
	if value: print("PASS: ", description)
	else: failures += 1; push_error("FAIL: " + description)
