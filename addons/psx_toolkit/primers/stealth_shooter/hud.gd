extends "res://addons/psx_toolkit/primers/action_3d/hud.gd"

var assignment: Label
var meter: ColorRect
var reading: Label
var result_open := false

func _ready() -> void:
	super._ready()
	var ribbon := ColorRect.new()
	ribbon.color = Color("101b2beb")
	ribbon.size = Vector2(426, 32)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ribbon)
	move_child(ribbon, 0)
	status.position = Vector2(8, 1)
	assignment = _label(Vector2(8, 15), 10)
	assignment.modulate = Color("ffda97")
	reading = _label(Vector2(312, 3), 9)
	var track := ColorRect.new()
	track.position = Vector2(312, 20)
	track.size = Vector2(99, 3)
	track.color = Color("40565b")
	add_child(track)
	meter = ColorRect.new()
	meter.size.y = 3
	track.add_child(meter)
	move_child(panel, -1)

func _process(delta: float) -> void:
	notice_time -= delta
	if notice_time <= 0: notice.text = ""
	status.text = "NIGHT SIGNAL     HP %03d     %s" % [actor.health.current, "CROUCHED" if actor.crouched else "STANDING"]
	assignment.text = get_parent().objective_text()
	var level := 0.0
	var alert := false
	for drone in get_tree().get_nodes_in_group("signal_patrol"):
		if drone.current <= 0: continue
		level = maxf(level, drone.suspicion)
		alert = alert or drone.engaged
	var tint := Color("ff7065") if alert else (Color("ffcb6d") if level > 0 else Color("76e6d0"))
	reading.text = "ALERT" if alert else ("SUSPICION  %d%%" % roundi(level * 100) if level > 0 else "UNSEEN")
	reading.modulate = tint
	meter.color = tint
	meter.size.x = 99 * level
	var nearby := actor.nearest()
	prompt.text = "E / X   " + nearby.caption if nearby != null else "C / B  crouch     LT / RMB  focus     RT / LMB  pulse"
	reticle.visible = not actor.dead and not get_node("/root/PSX").player_locked
	reticle.position = get_viewport().get_visible_rect().size * 0.5
	reticle.modulate = Color("65ffd3") if is_instance_valid(actor.cameras.focus_target) else Color.WHITE
	prompt.visible = reticle.visible

func finish() -> void:
	actor.prepare_save_menu()
	get_node("/root/PSX").player_locked = true
	result_open = true
	panel.show()
	_clear()
	_title("PLATFORM 4    /    LAST SERVICE")
	_title("Signal reel delivered")
	_title("Dispatch report   /   " + ("Alarm raised" if get_node("/root/PSX").get_flag(&"night:alarm") else "Ghost run"))
	_button("Continue exploring", func():
		result_open = false
		panel.hide()
		get_node("/root/PSX").player_locked = false
		actor.release_required = true
	).grab_focus()

func show_defeat() -> void:
	actor.prepare_save_menu()
	panel.show()
	_clear()
	_title("SIGNAL LOST")
	_title("Relay and reel progress retained")
	_button("Retry from depot entrance", func(): get_tree().reload_current_scene()).grab_focus()
	_button("Load saved game", func(): get_node("/root/PSX").saves.open_menu(null, "", true))
