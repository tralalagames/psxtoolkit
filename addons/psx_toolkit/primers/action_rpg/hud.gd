extends "res://addons/psx_toolkit/primers/survival_horror/hud.gd"

var hp_fill: ColorRect
var charge_fill: ColorRect
var ammo: Label
var objective: Label
var field: Label
var menu: ColorRect
var choices: Label
var help: Label

func _ready() -> void:
	super._ready()
	reticle.hide()
	_strip(Vector2.ZERO, Vector2(426, 27), Color("101d28ed"), true)
	_strip(Vector2(0, 218), Vector2(426, 22), Color("101d28ed"), true)
	status.position = Vector2(8, 1)
	field = _label(Vector2(79, 1), 10)
	ammo = _label(Vector2(149, 1), 10)
	objective = _label(Vector2(217, 5), 10)
	hp_fill = _meter(8, Color("e29287"))
	charge_fill = _meter(79, Color("8de4cd"))
	notice.position = Vector2(8, 198)
	notice.add_theme_constant_override("outline_size", 3)
	menu = _strip(Vector2(8, 64), Vector2(164, 121), Color("12212df5"))
	var title_label := _menu_label(Vector2(10, 6), 10)
	title_label.text = "FIELD COMMAND"
	title_label.modulate = Color("99e9ce")
	choices = _menu_label(Vector2(10, 26), 12)
	help = _menu_label(Vector2(10, 88), 9)
	help.modulate = Color("c5cec9")
	menu.hide()
	actor.command_changed.connect(_draw_command)
	var uplink := actor.get_parent().get_node_or_null("Uplink")
	if uplink != null: uplink.completed.connect(_complete)

func _menu_label(at: Vector2, pixels: int) -> Label:
	var label := _label(at, pixels)
	label.reparent(menu, false)
	return label

func _strip(at: Vector2, dimensions: Vector2, color: Color, behind := false) -> ColorRect:
	var strip := ColorRect.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.position = at
	strip.size = dimensions
	strip.color = color
	add_child(strip)
	if behind: move_child(strip, 0)
	return strip

func _meter(x: float, color: Color) -> ColorRect:
	var track := _strip(Vector2(x, 18), Vector2(61, 3), Color("43545d"))
	var fill := ColorRect.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.color = color
	fill.size = track.size
	track.add_child(fill)
	return fill

func _process(delta: float) -> void:
	var player := actor as PSXActionRPGPlayer
	hp_fill.size.x = 61.0 * player.health.current / player.health.maximum
	charge_fill.size.x = 0.61 * player.charge
	status.text = "HP   %03d" % player.health.current
	field.text = "CMD   READY" if player.charge >= 100 else "CMD   %02d%%" % int(player.charge)
	ammo.text = "MAG  %d/%d" % [player.combat.rounds, player.combat.capacity()] if player.combat.capacity() > 0 else ""
	ammo.modulate = Color("ffae88") if player.combat.rounds == 0 else Color.WHITE
	objective.text = player.get_parent().objective_text()
	var marker := player.nearest()
	if player.choosing: prompt.text = "↑↓ / D-pad   Choose      E / A   Confirm      Q / Y   Cancel"
	elif player.combat.reload_left > 0: prompt.text = "Reloading  ·  WASD / Stick   Walk"
	elif marker != null: prompt.text = "E / A   " + marker.caption
	elif player.combat.needs_reload() and (player.combat.rounds == 0 or not player.get_parent().battle_active()):
		prompt.text = "Q / Y   Reload via field commands" if player.charge >= 100 else "Keep moving  ·  Reload at full CMD"
	elif player.get_parent().battle_active(): prompt.text = "J / RT   Fire      Q / Y   Command      Shift / L3   Run"
	else: prompt.text = "WASD / Stick   Move      Shift / L3   Run      Tab / Select   Bag"
	notice_time -= delta
	if notice_time <= 0: notice.text = ""

func _draw_command() -> void:
	var player := actor as PSXActionRPGPlayer
	menu.visible = player.choosing
	var options := PackedStringArray(["ARC BURST", "MEND"])
	if player.combat.capacity() > 0: options.append("RELOAD")
	var lines := PackedStringArray()
	for i in options.size():
		if not player.get_parent().battle_active() and i != player.Command.RELOAD: continue
		lines.append(("›  " if i == player.selected_command else "    ") + options[i])
	choices.text = "\n".join(lines)
	match player.selected_command:
		player.Command.ARC_BURST: help.text = "%d damage within %.1f m" % [player.rules.burst_damage, player.rules.burst_radius]
		player.Command.MEND: help.text = "Restore %d health" % player.rules.mend_health
		player.Command.RELOAD: help.text = "Refill magazine  ·  %d / %d" % [player.combat.rounds, player.combat.capacity()]
	help.text += "\nCosts one full charge"

func show_defeat() -> void:
	super.show_defeat()
	_button("Retry this encounter", actor.retry_encounter).grab_focus()

func _complete(_player: Node) -> void:
	panel.show()
	_clear()
	_title("FINAL BROADCAST   /   SIGNAL RECEIVED")
	_title("The sample is sealed. The night crew can return.")
	_button("Replay the encounter", func():
		get_node("/root/PSX").set_flag(actor.get_parent().clear_flag, false)
		get_node("/root/PSX").player_locked = false
		actor.retry_encounter()
	).grab_focus()
	get_node("/root/PSX").player_locked = true

func _exit_tree() -> void:
	if panel != null and panel.visible and not actor.dead:
		get_node("/root/PSX").player_locked = false
