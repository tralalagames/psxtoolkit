extends "res://addons/psx_toolkit/primers/action_3d/hud.gd"

func _ready() -> void:
	super._ready()
	reticle.hide()
	for y in [0, 217]:
		var band := ColorRect.new()
		band.position.y = y
		band.size = Vector2(426, 23)
		band.color = Color("182d32df")
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(band)
		move_child(band, 0)

func _process(delta: float) -> void:
	var mill := actor.get_parent().get_node_or_null("Course/MillBell")
	var nearby := actor.nearest()
	status.text = actor.get_parent().title
	if mill != null:
		status.text += "    BELLS %d    SEEDS %d" % [actor.inventory.count(&"wind_bell"), actor.inventory.count(&"sun_seed")]
		if get_node("/root/PSX").get_flag(mill.completion_flag): status.text += "    MILL AWAKE"
	if nearby != null: prompt.text = "E / B    " + nearby.caption
	elif mill != null and actor.inventory.count(&"wind_bell") >= mill.bells_required and not get_node("/root/PSX").get_flag(mill.completion_flag):
		prompt.text = "Return to the red-roofed mill and ring its bell"
	elif mill != null and actor.inventory.count(&"wind_bell") < mill.bells_required:
		prompt.text = "Find %d wind bells    ·    Space / A   Jump     Esc / Start   Moves" % mill.bells_required
	else: prompt.text = "Space / A   Jump       Esc / Start   Moves"
	notice_time -= delta
	if notice_time <= 0: notice.text = ""

func toggle_pause() -> void:
	super.toggle_pause()
	if actor.paused:
		_title("WASD / LS   Move     Mouse / RS   Orbit")
		_title("Shift / L3   Run     V / RB   Recenter")
		_title("Space / A   Jump" + ("   ·   Tap again for an air jump" if actor.rules.double_jump else ""))
		if actor.rules.glide: _title("Hold jump while descending to glide")
		if actor.rules.spin_enabled: _title("J / X   Spin through seed crates")
		if actor.rules.capture_enabled: _title("F / Y   Swing net near a meadow sprite")

func finish() -> void:
	actor.prepare_save_menu()
	actor.paused = true
	get_node("/root/PSX").player_locked = true
	panel.show()
	_clear()
	_title("BELLWIND ISLE   /   THE MILL SINGS")
	_title("The sails are turning again.")
	_title("%d wind bells   ·   %d sun seeds" % [actor.inventory.count(&"wind_bell"), actor.inventory.count(&"sun_seed")])
	if actor.rules.capture_enabled: _title("Meadow sprites rescued   %d" % actor.inventory.count(&"meadow_sprite"))
	_button("Keep exploring", toggle_pause).grab_focus()
