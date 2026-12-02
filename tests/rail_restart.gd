extends SceneTree
var failures := 0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var psx := root.get_node("PSX")
	psx.saves.storage_root = "user://psx-rail-restart-test"
	var world := load("res://examples/platformer_3d/world.tres") as PSXStageWorld
	if "--read" in OS.get_cmdline_user_args():
		psx.saves.select_game(world.save_profile)
		var result: Dictionary = await psx.saves.load_slot(1)
		_check(result.ok, "Fresh process loads 3D disk save")
		if result.ok:
			var hero := current_scene.get_node("Player") as PSXRailPlayer
			_check(current_scene.stage_id == &"windway" and absf(hero.movement.progress - 15.5) < 0.1, "Fresh process restores stage and rail position")
			_check(hero.health.current == 2 and hero.inventory.count(&"sky_coins") == 9 and hero.inventory.count(&"sky_relic") == 1, "Fresh process restores HP, currency and key items")
			_check(hero.inventory.equipped(&"weapon").id == &"sky_carbine" and hero.inventory.equipped(&"ability").id == &"sky_bolt", "Fresh process restores weapon and ability equipment")
			_check(psx.get_flag(world.flag(&"windway", "secret")), "Fresh process restores hidden-stage unlock")
	else:
		await psx.stages.enter(world, &"windway")
		var hero := current_scene.get_node("Player") as PSXRailPlayer
		hero.position = hero.rail.point(15.5) + Vector3.UP * 0.02
		hero.after_spawn()
		for frame in 10: await physics_frame
		hero.health.current = 2
		hero.inventory.grant(load("res://examples/platformer_3d/sky_coins.tres"), 8)
		hero.inventory.grant(load("res://examples/platformer_3d/sky_relic.tres"))
		hero.inventory.equip(&"weapon", &"sky_carbine")
		psx.set_flag(world.flag(&"windway", "secret"), true)
		_check(psx.saves.save_slot(1, hero, "Chapter 1: Skygarden memories", true).ok, "3D stage writes restart fixture")
	quit(0 if failures == 0 else 1)
func _check(value: bool, description: String) -> void:
	if value: print("PASS: ", description)
	else: failures += 1; push_error("FAIL: " + description)
