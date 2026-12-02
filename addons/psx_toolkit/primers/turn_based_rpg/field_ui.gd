extends CanvasLayer
var actor: Node
var title := ""
var hud: Label
var hint: Label
var panel: Panel
var content: Control
var notice := ""
var notice_left := 0.0
func _ready() -> void:
	layer = 40
	var top := ColorRect.new()
	top.size = Vector2(426, 23)
	top.color = Color("152635")
	add_child(top)
	hud = _label(self, "", Vector2(8, 4), 10)
	var bottom := ColorRect.new()
	bottom.position = Vector2(0, 211)
	bottom.size = Vector2(426, 29)
	bottom.color = Color("152635")
	add_child(bottom)
	hint = _label(self, "", Vector2(8, 213), 9)
	hint.add_theme_constant_override("line_spacing", -2)
	actor.message.connect(func(text): notice = text; notice_left = 3)
	panel = Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("152635")
	style.border_color = Color("d7bc86")
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(8, 8)
	panel.size = Vector2(410, 224)
	add_child(panel)
	content = Control.new()
	panel.add_child(content)
	panel.hide()
func _process(delta: float) -> void:
	hud.text = "%s   PARTY HP %d/%d   GOLD %d" % [title, actor.health.current, actor.health.maximum, actor.inventory.count(actor.profile.currency.id)]
	var marker: Node = actor.explorer.find_interaction()
	hint.text = "WASD / stick: move   Shift / RT: run   E / A: interact\nTab / Select: inventory   M / Start: party   L / B: quick item"
	if marker != null: hint.text = marker.caption + "  [E / A]\nM / Start: party   Tab / Select: inventory"
	notice_left = maxf(0, notice_left - delta)
	if notice_left > 0: hint.text = notice
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pf_map") and not event.is_echo():
		var psx := get_node("/root/PSX")
		if panel.visible: close()
		elif not psx.player_locked:
			psx.player_locked = true
			actor.prepare_save_menu()
			panel.show()
			_summary()
		get_viewport().set_input_as_handled()
	elif panel.visible and event.is_action_pressed("ui_cancel"): close(); get_viewport().set_input_as_handled()
func close() -> void:
	panel.hide()
	get_node("/root/PSX").player_locked = false
	actor.release_required = true
func _clear() -> void:
	for child in content.get_children(): content.remove_child(child); child.queue_free()
func _summary() -> void:
	_clear()
	_label(content, "PARTY / " + actor.profile.title, Vector2(10, 7), 12)
	for index in actor.party.members.size():
		var member: Dictionary = actor.party.members[index]
		var stats: Dictionary = actor.party.stats(index)
		var definition: PSXRPGCharacter = actor.party.definition(index)
		var at := Vector2(10, 34 + index * (151.0 / actor.party.members.size()))
		var level_text := "MAX" if member.level >= actor.profile.rules.maximum_level else "%d to next" % (actor.profile.rules.threshold(int(member.level) + 1) - member.xp)
		_label(content, "%s / %s / Lv%d / %s\nHP %d/%d  MP %d/%d  ATK %d DEF %d MAG %d" % [definition.title, definition.role, member.level, level_text, member.hp, stats.hp, member.mp, stats.mp, stats.attack, stats.defense, stats.magic], at, 9)
		_button("Magic", Vector2(324, at.y), func(): _magic(index), member.hp <= 0)
	_button("Close", Vector2(320, 193), close)
	_label(content, "Equipment: Tab, then U/O to choose a member", Vector2(10, 199), 9)
func _magic(source: int) -> void:
	_clear()
	_label(content, actor.party.definition(source).title + " / field magic", Vector2(10, 10), 12)
	var index := 0
	for skill in actor.party.skills(source):
		var usable: bool = skill.effect in [PSXRPGSkill.Effect.HEAL, PSXRPGSkill.Effect.RESTORE_MP, PSXRPGSkill.Effect.REVIVE] and actor.party.members[source].mp >= skill.mp_cost
		_button("%s (%d MP)" % [skill.title, skill.mp_cost], Vector2(10, 40 + index * 27), func(): _targets(source, skill), not usable)
		index += 1
	_button("Back", Vector2(320, 193), _summary)
func _targets(source: int, skill: PSXRPGSkill) -> void:
	if skill.target in [PSXRPGSkill.Target.ALL_ALLIES, PSXRPGSkill.Target.SELF]:
		if actor.party.members[source].mp >= skill.mp_cost and actor.party.apply_field_action(source, skill, source): actor.party.members[source].mp -= skill.mp_cost
		_summary()
		return
	_clear()
	_label(content, skill.title + " / choose party member", Vector2(10, 10), 12)
	for index in actor.party.members.size():
		_button(actor.party.definition(index).title, Vector2(10, 42 + index * 34), func():
			if actor.party.members[source].mp >= skill.mp_cost and actor.party.apply_field_action(index, skill, source): actor.party.members[source].mp -= skill.mp_cost
			_summary()
		)
	_button("Back", Vector2(320, 193), _summary)
func _button(text: String, at: Vector2, callback: Callable, disabled := false) -> void:
	var button := Button.new()
	button.position = at
	button.text = text
	button.add_theme_font_size_override("font_size", 10)
	button.disabled = disabled
	button.pressed.connect(callback)
	content.add_child(button)
	if not disabled and get_viewport().gui_get_focus_owner() == null: button.grab_focus()
func _label(parent: Node, text: String, at: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label
