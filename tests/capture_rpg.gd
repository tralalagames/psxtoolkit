extends SceneTree
var psx: Node
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX")
	psx.saves.storage_root = "user://rpg-captures/" + str(Time.get_ticks_usec())
	change_scene_to_file("res://examples/timeline/workshop.tscn")
	await scene_changed
	await capture("workshop")
	for dimension in ["2d", "3d"]:
		var folder: String = "res://examples/rpg_" + dimension
		await psx.rpg.enter(load(folder + "/rpg_profile.tres"))
		for frame in 8: await physics_frame
		await capture("field-" + dimension)
		var actor := current_scene.get_node("Player")
		for index in (4 if dimension == "3d" else 3):
			await psx.rpg.start(actor, load(folder + "/encounter_%d.tres" % index))
			await capture("battle-" + dimension + "-%d" % index)
			var battle: PSXRPGBattle = psx.rpg.battle
			if dimension == "3d":
				psx.rpg.ui.view.play_action({"source": 0, "targets": [3], "amounts": [14], "skill": battle.profile.attack})
				await create_timer(0.24).timeout
				await capture("attack-" + dimension + "-%d" % index)
				await create_timer(0.7).timeout
			if index == 0:
				psx.rpg.ui.set_process(false)
				for step in 150:
					if battle.phase == PSXRPGBattle.Phase.RESULT: break
					if battle.phase == PSXRPGBattle.Phase.RESOLVE: battle.resolve_next()
					else: battle.submit(battle.profile.attack, battle.targets(battle.current, battle.profile.attack)[0])
				psx.rpg.ui.set_process(true)
				await create_timer(1.1).timeout
				await capture("victory-" + dimension)
			else: battle.flee()
			await psx.rpg.finish()
		var event := InputEventAction.new(); event.action = &"pf_map"; event.pressed = true
		for child in current_scene.get_children():
			if child.get_script() == load("res://addons/psx_toolkit/primers/turn_based_rpg/field_ui.gd"):
				child._unhandled_input(event)
				await capture("party-" + dimension)
				child.close()
		event.action = &"pf_inventory"
		for child in current_scene.get_children():
			if child.get_script() == load("res://addons/psx_toolkit/primers/turn_based_rpg/inventory_ui.gd"):
				child._input(event)
				await capture("inventory-" + dimension)
				child._input(event)
		for frame in 6: await physics_frame
		print("Save capture: ", psx.saves.save_slot(1, actor, "Chapter 1: A spark awakens"))
		psx.saves.open_menu(actor, "Chapter 1: A spark awakens")
		await capture("save-" + dimension)
		psx.saves.menu.close()
	quit()
func capture(name: String) -> void:
	for frame in 3: await process_frame
	RenderingServer.force_draw(true)
	DirAccess.make_dir_recursive_absolute("res://tests/artifacts/rpg")
	print("Capture ", name, ": ", root.get_texture().get_image().save_png("res://tests/artifacts/rpg/" + name + ".png"))
