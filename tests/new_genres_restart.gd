extends SceneTree
var failed := false
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var psx:=root.get_node("PSX"); psx.saves.storage_root="user://genres-013-restart"
	for row in [["tactics","crossing"],["rail_shooter_2d","route"],["rail_shooter_3d","route"],["rhythm","pulse"]]:
		psx.saves.select_game(load("res://examples/%s/save_profile.tres" % row[0]))
		if "--read" in OS.get_cmdline_user_args():
			var result: Dictionary=await psx.saves.load_slot(1); check(result.ok,row[0]+" loads from disk in a fresh process")
			if result.ok:
				var hero: Node=current_scene.get_node("Player")
				if row[0]=="tactics": check(hero.party.members[0].level==2 and hero.party.members[0].xp==25 and current_scene.finished,"Tactical level, XP and battle completion survive restart")
				else: check(current_scene.finished and current_scene.score==700 and hero.inventory.count(&"score")==700,"Session best score, shared inventory and Continue menu survive restart")
		else:
			change_scene_to_file("res://examples/%s/%s.tscn" % row); await scene_changed
			for i in 6: await physics_frame
			var hero: Node=current_scene.get_node("Player")
			if row[0]=="tactics": hero.party.grant_xp(25); psx.set_flag(current_scene.clear_key(),true); current_scene.finished=true; current_scene.won=true
			else: current_scene.score=700; current_scene.best_combo=7; current_scene.finish(true)
			check(psx.saves.save_slot(1,hero,"Stage cleared",true).ok,row[0]+" writes a checkpoint")
		if current_scene!=null: current_scene.queue_free(); await process_frame
	quit(1 if failed else 0)
func check(ok: bool,label: String) -> void:
	if ok: print("PASS: ",label)
	else: failed=true; push_error("FAIL: "+label)
