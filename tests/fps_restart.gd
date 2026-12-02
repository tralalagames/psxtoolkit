extends SceneTree
var failed := false
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var psx := root.get_node("PSX"); psx.saves.storage_root = "user://fps-restart"
	psx.saves.select_game(load("res://examples/fps/save_profile.tres"))
	if "--read" in OS.get_cmdline_user_args():
		var result: Dictionary = await psx.saves.load_slot(1)
		_check(result.ok, "Fresh process loads the FPS save")
		if result.ok:
			var hero: PSXFPSPlayer = current_scene.get_node("Player")
			_check(hero.combat.loaded() == 5 and hero.inventory.count(&"rounds") == 56, "Magazine and reserve survive a full process restart without refilling")
			_check(hero.health.current == 64 and psx.get_flag(&"fps:guard") and hero.inventory.count(&"red_key") == 1, "FPS health, access card and defeated enemy survive restart")
	else:
		change_scene_to_file("res://examples/fps/outpost.tscn"); await scene_changed
		for frame in 10: await physics_frame
		var hero: PSXFPSPlayer = current_scene.get_node("Player")
		for shot in 3: hero.combat.cooldown = 0; hero.combat.fire()
		hero.health.current = 64; psx.set_flag(&"fps:guard", true); hero.inventory.grant(load("res://examples/fps/red_key.tres"))
		_check(psx.saves.save_slot(1, hero, "Chapter 1: Dead frequency", true).ok, "FPS writes a disk save using the shared service")
	quit(1 if failed else 0)
func _check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else: failed = true; push_error(label)
