extends SceneTree
var failures := 0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var psx := root.get_node("PSX")
	psx.saves.storage_root = "user://action-primer-restart-test"
	var write := "write" in OS.get_cmdline_user_args()
	for folder in ["survival_horror", "action_3d"]:
		var entry := "entrance" if folder == "survival_horror" else "plaza"
		change_scene_to_file("res://examples/" + folder + "/" + entry + ".tscn"); await scene_changed
		for frame in 12: await physics_frame
		var hero := current_scene.get_node("Player")
		if write:
			hero.health.current = 53
			hero.inventory.deposit(&"herb" if folder == "survival_horror" else &"repair")
			psx.set_flag(&"restart:puzzle", true)
			var enemy := current_scene.get_node("HallSpecimen" if folder == "survival_horror" else "Scout"); enemy.receive_hit(1000)
			_check(psx.saves.save_slot(3, hero, "Chapter 1: Persistent memories", true).ok, folder + " writes a real save")
		else:
			var result: Dictionary = await psx.saves.load_slot(3)
			hero = current_scene.get_node("Player")
			_check(result.ok and hero.health.current == 53 and psx.get_flag(&"restart:puzzle"), folder + " restores health and progress in a fresh process")
			_check(hero.inventory.storage().get("herb" if folder == "survival_horror" else "repair", 0) > 0, folder + " restores stored inventory")
			_check(current_scene.get_node("HallSpecimen" if folder == "survival_horror" else "Scout").current == 0, folder + " restores defeated enemy state")
			_check(hero.inventory.equipped(&"weapon") != null, folder + " restores equipped weapon")
	quit(0 if failures == 0 else 1)
func _check(value: bool, text: String) -> void:
	if value: print("PASS: ", text)
	else: failures += 1; push_error("FAIL: " + text)
