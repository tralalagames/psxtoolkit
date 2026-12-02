extends CanvasLayer
var info: Label
var party_info: Label
var actions: VBoxContainer
var detail: Label
var skill_index := 0
var target_info: Label
var order_info: Label
func _ready() -> void:
	layer = 25
	info = label(Vector2(6,4),10); party_info = label(Vector2(6,181),8); party_info.add_theme_constant_override("line_spacing",-2); detail = label(Vector2(6,228),7)
	target_info = label(Vector2(309,187),8); target_info.add_theme_constant_override("line_spacing",-2); order_info = label(Vector2(309,5),8)
	var panel := PanelContainer.new(); panel.position = Vector2(309,38); panel.size.x = 113; add_child(panel); actions = VBoxContainer.new(); panel.add_child(actions)
func label(at: Vector2, size: int) -> Label:
	var node := Label.new(); node.position = at; node.add_theme_font_size_override("font_size",size); node.add_theme_color_override("font_shadow_color",Color.BLACK); node.add_theme_constant_override("shadow_offset_x",1); node.add_theme_constant_override("shadow_offset_y",1); add_child(node); return node
func button(text: String, callback: Callable) -> void:
	var node := Button.new(); node.text = text; node.add_theme_font_size_override("font_size",9); node.focus_mode = Control.FOCUS_NONE; node.pressed.connect(callback); actions.add_child(node)
func refresh() -> void:
	if info == null: return
	var stage := get_parent(); var hero: PSXTacticsPlayer = stage.hero
	info.text = "%s / ROUND %d\n%s" % [stage.title,stage.round_number,stage.notice]
	order_info.text = "NEXT: "
	for i in mini(2,stage.order.size()): order_info.text += ("\n" if i > 0 else "") + str(stage.units[stage.order[i]].definition.title)
	target_info.text = ""
	for i in stage.units.size():
		var target_unit: Dictionary = stage.units[i]
		if target_unit.cell != stage.cursor: continue
		target_info.text = "%s\nHP %d/%d" % [target_unit.definition.title,target_unit.hp,stage.stats(i).hp]
		if stage.player_turn() and stage.selected_skill != null and stage.can_target(stage.active,i,stage.selected_skill):
			var amount: int = stage.profile.rules.amount(stage.stats(stage.active),stage.stats(i),stage.selected_skill,target_unit.guard,target_unit.definition.weakness)
			if stage.selected_skill.effect==PSXRPGSkill.Effect.DAMAGE and stage.board.height_at(stage.units[stage.active].cell)>stage.board.height_at(target_unit.cell): amount += stage.job(stage.active).height_advantage_bonus
			target_info.text += "\nEffect %d / MP %d" % [amount,stage.selected_skill.mp_cost]
	party_info.text = ""
	for i in hero.party.members.size():
		var member: Dictionary = hero.party.members[i]; var stats := hero.party.stats(i)
		party_info.text += "%s Lv%d HP %d/%d MP %d/%d\n" % [hero.party.definition(i).title,member.level,member.hp,stats.hp,member.mp,stats.mp]
	detail.text = "Arrows/stick: cursor  Space/A: confirm  J/X: attack  I/Y: skill  O/RB: end"
	for child in actions.get_children(): actions.remove_child(child); child.queue_free()
	if not stage.started or stage.finished:
		if not stage.finished: button("Begin / A",stage.begin)
		if stage.finished and stage.won and not stage.next_scene.is_empty(): button("Next battle",func(): get_node("/root/PSX").enter_adventure_room(stage.next_scene,stage.profile.transition))
		if stage.finished and not stage.won: button("Retry",stage.retry)
		if not stage.finished or stage.won: button("Save",func(): get_node("/root/PSX").saves.open_menu(hero,stage.title))
		button("Load",func(): get_node("/root/PSX").saves.open_menu(null,"",true))
		if not stage.profile.menu_scene.is_empty(): button("Workshop",func(): get_tree().change_scene_to_file(stage.profile.menu_scene))
		detail.text = "Tab/Back: party equipment  Enter/A: begin  U/LB: save  Esc: load"
	elif stage.player_turn():
		button("Move / U",func(): stage.mode = "move"; stage.refresh())
		button("Attack / J",func(): target(stage.profile.attack))
		button("Skill / I",choose_skill)
		button("Tonic / L",choose_item)
		button("Guard / Shift",func(): stage.act(stage.active,stage.profile.guard); stage.next_turn())
		button("End turn / O",stage.next_turn)
		var unit: Dictionary = stage.units[stage.active]; var stats: Dictionary = stage.stats(stage.active)
		info.text += "\n%s HP %d/%d / Move %s / Act %s" % [unit.definition.title,unit.hp,stats.hp,"used" if stage.moved else "ready","used" if stage.acted else "ready"]
func target(skill: PSXRPGSkill, item: StringName = &"") -> void:
	var stage := get_parent(); stage.mode = "target"; stage.selected_skill = skill; stage.selected_item = item; stage.notice = "Select target: " + skill.title; stage.refresh()
func choose_skill() -> void:
	var stage := get_parent(); var skills: Array[PSXRPGSkill] = stage.hero.party.skills(stage.units[stage.active].member)
	if skills.is_empty(): stage.notice = "No skills learned yet"; stage.refresh(); return
	target(skills[skill_index % skills.size()]); skill_index += 1
func choose_item() -> void:
	var stage := get_parent(); var items: Array[PSXItem] = []
	for item in stage.hero.inventory.catalog().values():
		if item.category == PSXItem.Category.CONSUMABLE and item.behavior is PSXRPGSkill and stage.hero.inventory.count(item.id) > 0: items.append(item)
	if items.is_empty(): return
	var item: PSXItem = items[skill_index % items.size()]; skill_index += 1; target(item.behavior,item.id)
func _unhandled_input(event: InputEvent) -> void:
	var stage := get_parent()
	if event.is_echo() or get_node("/root/PSX").player_locked: return
	if event.is_action_pressed("pf_pause"): get_node("/root/PSX").saves.open_menu(null,"",true); get_viewport().set_input_as_handled(); return
	if not stage.started or stage.finished:
		if event.is_action_pressed("pf_jump") or event.is_action_pressed("pf_interact"):
			if stage.finished and stage.won and not stage.next_scene.is_empty(): get_node("/root/PSX").enter_adventure_room(stage.next_scene,stage.profile.transition)
			elif stage.finished and not stage.won: stage.retry()
			elif not stage.started: stage.begin()
			get_viewport().set_input_as_handled()
		if event.is_action_pressed("pf_previous"): get_node("/root/PSX").saves.open_menu(stage.hero,stage.title)
		return
	if not stage.player_turn(): return
	if event.is_action_pressed("pf_attack"): target(stage.profile.attack)
	elif event.is_action_pressed("pf_ability"): choose_skill()
	elif event.is_action_pressed("pf_item"): choose_item()
	elif event.is_action_pressed("pf_next"): stage.next_turn()
	elif event.is_action_pressed("pf_previous"): stage.mode = "move"; stage.refresh()
	elif event.is_action_pressed("pf_run"): stage.act(stage.active,stage.profile.guard); stage.next_turn()
	else: return
	get_viewport().set_input_as_handled()
