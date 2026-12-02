extends SceneTree
var failures := 0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var psx := root.get_node("PSX")
	psx.saves.storage_root = "user://psx-side-restart-test"
	var reading := "--read" in OS.get_cmdline_user_args()
	for folder in ["platformer", "metroidvania"]:
		var world := load("res://examples/" + folder + "/world.tres") as PSXStageWorld
		if reading:
			psx.saves.select_game(world.save_profile)
			var result: Dictionary = await psx.saves.load_slot(1)
			_check(result.ok, folder + " loads from disk in a fresh process")
			if not result.ok: continue
			var player := current_scene.get_node("Player") as PSXSidePlayer
			if folder == "platformer":
				_check(current_scene.selected == &"ridge" and psx.get_flag(world.flag(&"meadow")), "Fresh process restores selected map node and unlocked route")
				_check(player.inventory.count(&"trail_coins") == 9 and player.health.current == 2, "Fresh process restores platformer currency and health")
			else:
				_check(player.inventory.count(&"wing_charm") == 1 and psx.get_flag(world.flag(&"laboratory", "visited")), "Fresh process restores metroidvania upgrade and room discovery")
				_check(player.inventory.equipped(&"weapon").id == &"trail_sword" and player.health.current == 4, "Fresh process restores sword equipment and exploration health")
				_check(current_scene.map_view.visible_rooms().size() == 2 and not current_scene.mini.visible, "Restored room map reveals saved rooms and stays off the HUD")
		else:
			await psx.stages.enter(world, world.start)
			var player := current_scene.get_node("Player") as PSXSidePlayer
			if folder == "platformer":
				psx.set_flag(world.flag(&"meadow"), true)
				current_scene.select_node(&"ridge")
				player.inventory.grant(load("res://examples/platformer/trail_coins.tres"), 8)
				player.health.current = 2
			else:
				player.inventory.grant(load("res://examples/metroidvania/wing_charm.tres"))
				psx.set_flag(world.flag(&"laboratory", "visited"), true)
				player.health.current = 4
				for frame in 12: await physics_frame
			_check(psx.saves.save_slot(1, player, "Restart test", true).ok, folder + " writes its own disk slot")
	quit(0 if failures == 0 else 1)
func _check(value: bool, text: String) -> void:
	if value: print("PASS: ", text)
	else: failures += 1; push_error("FAIL: " + text)
