extends SceneTree
var failures := 0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var psx := root.get_node("PSX")
	psx.saves.storage_root = "user://psx-rpg-restart-tests"
	for dimension in ["2d", "3d"]:
		var folder: String = "res://examples/rpg_" + dimension
		var profile := load(folder + "/rpg_profile.tres") as PSXRPGProfile
		if "--read" in OS.get_cmdline_user_args():
			psx.saves.select_game(profile.save_profile)
			var result: Dictionary = await psx.saves.load_slot(1)
			_check(result.ok, dimension + " RPG loads in a fresh process")
			if not result.ok: continue
			var hero := current_scene.get_node("Player")
			_check(current_scene.scene_file_path == folder + "/sanctum.tscn", "Fresh load restores the field room")
			_check(hero.party.members[0].level == 3 and hero.party.members[0].xp == 58 and hero.party.members[1].mp == 7 and hero.party.members[2].hp == 11, "Fresh load restores every member's level, XP, HP and MP")
			_check(hero.inventory.equipped(&"weapon").id == &"sunblade" and hero.inventory.count(&"star_seal") == 1 and hero.inventory.count(&"rpg_gold") == 97, "Fresh load restores party equipment, keys and money")
			_check(psx.get_flag(&"rpg_story_complete") and hero.party.skills(1).size() == 4, "Fresh load restores boss progress and unlocked spells")
		else:
			await psx.rpg.enter(profile, folder + "/sanctum.tscn")
			var hero := current_scene.get_node("Player")
			for frame in 12: await physics_frame
			hero.party.grant_xp(58)
			hero.inventory.grant(load(folder + "/sunblade.tres"))
			hero.inventory.grant(load(folder + "/star_seal.tres"))
			hero.inventory.grant(profile.currency, 72)
			hero.inventory.equip(&"weapon", &"sunblade")
			hero.party.members[1].mp = 7; hero.party.members[2].hp = 11; hero.party.sync_health()
			psx.set_flag(&"rpg_story_complete", true)
			_check(psx.saves.save_slot(1, hero, "Chapter 1: The Starwell awakened", true).ok, dimension + " RPG writes a disk slot")
	quit(0 if failures == 0 else 1)
func _check(value: bool, description: String) -> void:
	if value: print("PASS: ", description)
	else: failures += 1; push_error("FAIL: " + description)
