extends CanvasLayer
var model: PSXRPGBattle
var service: Node
var ready_for_input := false
var screen: Control
var view: Control
var choices: Control
var status: Label
var heading: Label
var party_rows: Array[Label] = []
var result_panel: Panel
var timer := 0.0
var selection := "commands"
func _ready() -> void:
	layer = 110
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	var backdrop := ColorRect.new()
	backdrop.color = Color("142535")
	backdrop.size = Vector2(426, 240)
	screen.add_child(backdrop)
	view = model.layout.custom_view.instantiate() if model.layout.custom_view != null else (preload("res://addons/psx_toolkit/primers/turn_based_rpg/view_3d.gd").new() if model.layout.use_3d else preload("res://addons/psx_toolkit/primers/turn_based_rpg/view_2d.gd").new())
	screen.add_child(view)
	view.setup(model)
	heading = _label(model.encounter.title + " / " + model.layout.title, Vector2(8, 3), 10)
	status = _label("", Vector2(222, 148), 9)
	for index in model.party.members.size(): party_rows.append(_label("", Vector2(8, 148 + index * (86.0 / model.party.members.size())), 9))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(222, 166)
	scroll.size = Vector2(198, 72)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	screen.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 2)
	choices = grid
	scroll.add_child(choices)
	model.changed.connect(func(): selection = "commands"; refresh())
	model.action_played.connect(func(event): timer = model.layout.action_seconds; view.play_action(event))
	refresh()
func _process(delta: float) -> void:
	if not ready_for_input: return
	timer = maxf(0, timer - delta)
	if timer <= 0:
		if model.phase == PSXRPGBattle.Phase.RESOLVE:
			timer = 0.12
			model.resolve_next()
		elif model.phase == PSXRPGBattle.Phase.RESULT and result_panel == null: _result()
func refresh() -> void:
	for index in party_rows.size():
		var unit: Dictionary = model.units[index]
		party_rows[index].text = "%s  Lv%d   %s\nHP %d/%d   MP %d/%d" % [model.title(index), unit.state.level, "KO" if not model.alive(index) else (">" if model.current == index and model.phase == PSXRPGBattle.Phase.COMMAND else ""), unit.state.hp, unit.stats.hp, unit.state.mp, unit.stats.mp]
	_clear()
	if model.phase == PSXRPGBattle.Phase.RESULT:
		status.text = model.outcome.capitalize()
		return
	if model.phase == PSXRPGBattle.Phase.RESOLVE:
		status.text = model.message
		return
	status.text = "%s / Round %d" % [model.title(model.current), model.round_number]
	_button("Attack", 0, func(): _targets(model.profile.attack), not model.can_choose(model.profile.attack))
	_button("Magic", 1, _magic)
	_button("Items", 2, _items)
	_button("Guard", 3, func(): model.submit(model.profile.guard, model.current))
	_button("Escape", 4, func(): model.flee(), not model.encounter.can_escape)
	_button("Undo", 5, func(): model.undo_command(), model.commands.is_empty())
	_focus()
func _magic() -> void:
	selection = "magic"
	_clear()
	var index := 0
	for skill in model.party.skills(model.current):
		_button("%s %dMP" % [skill.title, skill.mp_cost], index, func(): _targets(skill), not model.can_choose(skill))
		index += 1
	_button("Back", index, refresh)
	_focus()
func _items() -> void:
	selection = "items"
	_clear()
	var index := 0
	for item in model.available_items():
		_button("%s x%d" % [item.display_name, model.remaining(item.id)], index, func(): _targets(item.behavior, item.id), not model.can_choose(item.behavior, item.id))
		index += 1
	_button("Back", index, refresh)
	_focus()
func _targets(skill: PSXRPGSkill, item: StringName = &"") -> void:
	if skill.target in [PSXRPGSkill.Target.ALL_ENEMIES, PSXRPGSkill.Target.ALL_ALLIES, PSXRPGSkill.Target.SELF]:
		var valid := model.targets(model.current, skill)
		if not valid.is_empty(): model.submit(skill, valid[0], item)
		return
	selection = "targets"
	_clear()
	var index := 0
	for target in model.targets(model.current, skill):
		_button(model.title(target), index, func(): model.submit(skill, target, item))
		index += 1
	_button("Back", index, refresh)
	_focus()
func _result() -> void:
	result_panel = Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("152635")
	style.border_color = Color("d7bc86")
	style.set_border_width_all(1)
	result_panel.add_theme_stylebox_override("panel", style)
	result_panel.position = Vector2(38, 20)
	result_panel.size = Vector2(350, 210)
	screen.add_child(result_panel)
	var text := RichTextLabel.new()
	text.position = Vector2(12, 10)
	text.size = Vector2(326, 160)
	text.add_theme_font_size_override("normal_font_size", 11)
	text.text = model.report
	result_panel.add_child(text)
	var button := Button.new()
	button.text = "Return to the field" if model.outcome != "defeat" else "Recover at the entrance"
	button.position = Vector2(12, 178)
	button.size = Vector2(326, 24)
	button.add_theme_font_size_override("font_size", 11)
	button.pressed.connect(func(): service.finish())
	result_panel.add_child(button)
	button.grab_focus()
func _unhandled_input(event: InputEvent) -> void:
	if not ready_for_input or model.phase != PSXRPGBattle.Phase.COMMAND: return
	if event.is_action_pressed("ui_cancel"):
		if selection != "commands": selection = "commands"; refresh()
		else: model.undo_command()
		get_viewport().set_input_as_handled()
func _clear() -> void:
	for child in choices.get_children(): choices.remove_child(child); child.queue_free()
func _button(text: String, index: int, callback: Callable, disabled := false) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(94, 20)
	button.clip_text = true
	button.tooltip_text = text
	button.add_theme_font_size_override("font_size", 9)
	button.disabled = disabled or not ready_for_input
	button.pressed.connect(callback)
	choices.add_child(button)
func _focus() -> void:
	for button in choices.get_children():
		if not button.disabled: button.grab_focus(); break
func _label(text: String, at: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	screen.add_child(label)
	return label
