extends SceneTree
var failed := false
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var psx := root.get_node("PSX"); psx.saves.storage_root = "user://arcade-dungeon-restart"
	for row in [["shmup", "channel"], ["brawler", "docks"], ["dungeon", "vestibule"]]:
		psx.saves.select_game(load("res://examples/%s/save_profile.tres" % row[0]))
		if "--read" in OS.get_cmdline_user_args():
			var result: Dictionary = await psx.saves.load_slot(1); check(result.ok, row[0] + " disk save opens in a fresh process")
			if result.ok:
				var hero: Node = current_scene.get_node("Player")
				check(hero.health.current == 2 and psx.get_flag(&"restart:progress"), row[0] + " restores current health and progress")
				if row[0] == "shmup": check(hero.state().lives == 2 and hero.state().power == 2 and hero.inventory.count(&"score") == 750, "Ship lives, upgrades and score survive restart")
				if row[0] == "brawler": check(hero.inventory.count(&"food") == 1 and hero.inventory.equipped(&"weapon").id == &"gloves", "Brawler inventory and equipment survive restart")
				if row[0] == "dungeon": check(hero.state().level == 3 and hero.state().mana == 13 and hero.health.maximum == 90 and hero.inventory.equipped(&"ability").id == &"ember", "Dungeon level, mana, maximum health and spell survive restart")
		else:
			change_scene_to_file("res://examples/%s/%s.tscn" % row); await scene_changed
			for i in 15: await physics_frame
			var hero: Node = current_scene.get_node("Player"); hero.health.current = 2; psx.set_flag(&"restart:progress", true)
			if row[0] == "shmup":
				current_scene.cleared = true; psx.set_flag(current_scene.clear_key(), true); hero.state().lives = 2; hero.state().power = 2; hero.inventory.grant(load("res://examples/shmup/score.tres"), 750)
			if row[0] == "brawler": hero.inventory.consume(&"food")
			if row[0] == "dungeon": hero.gain_experience(90); hero.state().mana = 13; hero.health.current = 2
			check(psx.saves.save_slot(1, hero, "Restart checkpoint", true).ok, row[0] + " writes its disk save")
		if current_scene != null: current_scene.queue_free(); await process_frame
	quit(1 if failed else 0)
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else: failed = true; push_error("FAIL: " + label)
