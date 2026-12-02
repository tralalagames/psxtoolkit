extends "res://addons/psx_toolkit/primers/survival_horror/hud.gd"
func _process(delta: float) -> void:
	super._process(delta)
	status.text = "HP %d/%d   SHARDS %d   %s" % [actor.health.current, actor.health.maximum, actor.inventory.count(&"shards"), "FOCUS" if actor.aiming else "EXPLORING"]
	var nearby := actor.nearest()
	prompt.text = "E/X: " + nearby.caption if nearby != null else "WASD/LS: move  Mouse/RS: aim  R2: fire  A: jump"
	reticle.visible = not actor.dead and not get_node("/root/PSX").player_locked
func toggle_pause() -> void:
	if actor.paused:
		actor.paused = false; panel.hide(); get_node("/root/PSX").player_locked = false; actor.release_required = true; return
	actor.prepare_save_menu(); actor.paused = true; get_node("/root/PSX").player_locked = true
	panel.show(); _clear(); _title("PAUSED")
	_button("Resume", toggle_pause).grab_focus()
	if not actor.profile.menu_scene.is_empty(): _button(actor.profile.menu_caption, func(): get_node("/root/PSX").player_locked = false; get_tree().change_scene_to_file(actor.profile.menu_scene))
