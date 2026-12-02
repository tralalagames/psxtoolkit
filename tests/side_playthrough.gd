extends SceneTree
var psx: Node
var hero: PSXSidePlayer
var failures := 0
var checks := 0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX")
	var world := load("res://examples/platformer/world.tres") as PSXStageWorld
	await psx.stages.enter(world, &"meadow")
	_bind()
	# Run the normal route using the real motor, collision, enemies and goal area.
	var stage := current_scene
	for frame in 1500:
		if current_scene != stage or psx.stages.busy: break
		var jump := false
		if hero.is_on_floor():
			jump = (hero.position.x > 446 and hero.position.x < 482) or (hero.position.x > 916 and hero.position.x < 957)
			for enemy in get_nodes_in_group("side_enemy"):
				if not enemy.dead and enemy.position.x > hero.position.x and enemy.position.x - hero.position.x < 30: jump = true
		await physics_frame
		hero.step(1.0 / 60.0, {"move": 1.0, "run": true, "jump": jump})
	while psx.stages.busy: await process_frame
	_check(current_scene != stage and psx.get_flag(world.flag(&"meadow")), "Actual platform traversal reaches the normal goal and unlocks its route")
	await psx.stages.enter(world, &"meadow")
	_bind()
	await _steps(30)
	hero.position = Vector2(180, 198)
	hero.velocity = Vector2.ZERO
	await _steps(3)
	await _steps(1, {"move": 1.0, "jump": true, "run": true})
	await _steps(31, {"move": 1.0, "run": true})
	await _steps(7)
	_check(hero.position.y < 170 and hero.is_on_floor(), "One-way step catches a jump from below")
	# Check moving-platform transport independent of player acceleration.
	var mover := current_scene.get_node("Terrain/MovingPlatform") as AnimatableBody2D
	hero.position = mover.position + Vector2(0, -8)
	hero.velocity = Vector2.ZERO
	await _steps(8)
	var low := hero.position.x
	var high := hero.position.x
	for frame in 30:
		await _steps(1)
		low = minf(low, hero.position.x)
		high = maxf(high, hero.position.x)
	_check(high - low > 3 and absf(hero.position.x - mover.position.x) < 16 and hero.is_on_floor(), "Moving platform carries a standing player through a direction change")
	world = load("res://examples/metroidvania/world.tres")
	await psx.stages.enter(world, &"atrium")
	_bind()
	hero.inventory.grant(load("res://examples/metroidvania/wing_charm.tres"))
	hero.position = Vector2(500, 198)
	hero.velocity = Vector2.ZERO
	await _steps(5)
	await _steps(1, {"move": 1.0, "run": true, "jump": true})
	await _steps(19, {"move": 1.0, "run": true})
	await _steps(1, {"move": 1.0, "run": true, "jump": true})
	await _steps(23, {"move": 1.0, "run": true})
	await _steps(8)
	_check(hero.position.y < 115 and hero.is_on_floor(), "Double jump physically reaches the high exploration ledge")
	stage = current_scene
	for frame in 80:
		if psx.stages.busy or current_scene != stage: break
		await _steps(1, {"move": 1.0})
	while psx.stages.busy: await process_frame
	_check(current_scene.stage_id == &"archive", "Actual ability-gated door enters the connected archive")
	# A thin wall immediately in front of the player must stop muzzle fire.
	_bind()
	hero.inventory.grant(load("res://examples/metroidvania/trail_gun.tres"))
	hero.inventory.equip(&"weapon", &"trail_gun")
	hero.position = Vector2(200, 198)
	hero.facing = Vector2.RIGHT
	hero.aim = Vector2.RIGHT
	var enemy := current_scene.get_node("ArchiveGuardian") as PSXSideEnemy
	enemy.position = Vector2(235, 198)
	enemy.set_physics_process(false)
	var wall := StaticBody2D.new()
	wall.position = Vector2(208, 180)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(2, 36)
	collision.shape = shape
	wall.add_child(collision)
	current_scene.add_child(wall)
	await _steps(2)
	var hp := enemy.hit_points
	await _steps(30, {"shoot": true})
	_check(enemy.hit_points == hp, "Shots cannot emerge through a thin wall at the muzzle")
	print("Physical traversal checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)
func _bind() -> void:
	hero = current_scene.get_node("Player")
	hero.set_physics_process(false)
	hero.release_required = false
func _steps(count: int, frame: Dictionary = {}) -> void:
	for index in count:
		await physics_frame
		hero.step(1.0 / 60.0, frame)
func _check(value: bool, text: String) -> void:
	checks += 1
	if value: print("PASS: ", text)
	else: failures += 1; push_error("FAIL: " + text + " at " + str(hero.position))
