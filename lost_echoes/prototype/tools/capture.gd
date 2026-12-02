extends SceneTree
const ROOT := "res://lost_echoes/prototype/"
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	change_scene_to_file(ROOT + "courtyard.tscn"); await scene_changed
	for frame in 12: await physics_frame
	current_scene.get_node("HUD").photo = true
	await _capture("courtyard")
	current_scene.get_node("HUD").photo = false
	await _capture("gameplay")
	var hero: Node3D = current_scene.get_node("Player")
	current_scene.get_node("HUD").photo = true
	for row in 4:
		hero.facing = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][row]
		hero.combat.fire()
		for frame in 9: await physics_frame
		hero.paused = true
		await _capture("attack-" + ["north", "east", "south", "west"][row])
		hero.paused = false; hero.combat.cancel_action()
		for frame in 3: await physics_frame
	hero.position = Vector3(-1, 0.1, 3)
	for frame in 8: await physics_frame
	Input.action_press("sh_right"); Input.action_press("sh_run")
	for frame in 6: await physics_frame
	hero.paused = true; await _capture("dash-start"); hero.paused = false
	for frame in 17: await physics_frame
	hero.paused = true; await _capture("dash-loop"); hero.paused = false
	Input.action_release("sh_right"); Input.action_release("sh_run")
	for frame in 5: await physics_frame
	hero.paused = true; await _capture("dash-stop"); hero.paused = false
	for frame in 20: await physics_frame
	hero.position = Vector3(0, 0.1, 3)
	for frame in 8: await physics_frame
	Input.action_press("sh_up"); Input.action_press("sh_run")
	for frame in 6: await physics_frame
	hero.paused = true; await _capture("dash-north-start"); hero.paused = false
	for frame in 17: await physics_frame
	hero.paused = true; await _capture("dash-north-loop"); hero.paused = false
	Input.action_release("sh_up"); Input.action_release("sh_run")
	for frame in 22: await physics_frame
	hero.position = Vector3(0, 0.1, 3)
	for frame in 10: await physics_frame
	hero.facing = Vector3.RIGHT
	Input.action_press("sh_jump")
	for phase in [1, 2, 3, 4]:
		for frame in 90:
			await physics_frame
			if hero.jump.state == phase and hero.jump.animation_frame() == 1: break
		hero.paused = true
		await _capture("jump-" + ["", "start", "up", "down", "land"][phase])
		hero.paused = false
	Input.action_release("sh_jump")
	for frame in 25: await physics_frame
	current_scene.get_node("HUD").photo = false
	hero.position = Vector3(-2.7, 0.1, 1.5)
	for frame in 12: await physics_frame
	current_scene.get_node("Memory").activate(hero)
	await _capture("echo-discovered")
	var event := InputEventAction.new(); event.action = &"sh_inventory"; event.pressed = true
	current_scene.get_node("InventoryUI")._input(event)
	await _capture("inventory")
	current_scene.get_node("InventoryUI")._input(event)
	hero.position = Vector3(3.8, 0.1, 4.6)
	for frame in 16: await physics_frame
	current_scene.get_node("MemoryShrine").activate(hero)
	await _capture("save-slots")
	root.get_node("PSX").saves.menu.close()
	quit()
func _capture(file: String) -> void:
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	print("Capture ", file, ": ", error_string(image.save_png(ROOT + "captures/" + file + ".png")))
	image.resize(1278, 720, Image.INTERPOLATE_NEAREST)
	image.save_png(ROOT + "captures/" + file + "-3x.png")
