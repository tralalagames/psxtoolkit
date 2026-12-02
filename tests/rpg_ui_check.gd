extends SceneTree
var checks := 0
var failures := 0
var psx: Node
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	psx = root.get_node("PSX")
	psx.saves.storage_root = "user://psx-rpg-ui-tests/" + str(Time.get_ticks_usec())
	var profile := load("res://examples/rpg_2d/rpg_profile.tres") as PSXRPGProfile
	await psx.rpg.enter(profile)
	var hero := current_scene.get_node("Player")
	var party_menu := current_scene.get_node("PartyMenu")
	await _action("pf_map")
	_check(party_menu.panel.visible and psx.player_locked, "Party menu opens through its mapped action")
	await _action("pf_inventory")
	var inventory: Node
	for child in current_scene.get_children():
		if child.get_script() == load("res://addons/psx_toolkit/primers/turn_based_rpg/inventory_ui.gd"): inventory = child
	_check(inventory.screen.visible and not party_menu.panel.visible and psx.player_locked, "Inventory opens directly from the party menu without releasing gameplay")
	await _action("pf_next")
	_check(hero.inventory.selected_member == 1 and inventory._footer.text.begins_with("Mira"), "Inventory switches the equipment context with mapped shoulder actions")
	inventory.view.selected = hero.inventory.equipped(&"weapon")
	await _action("pf_attack")
	_check(hero.inventory.equipped(&"weapon") == null and hero.inventory.count(&"willow_staff") == 1, "Unequip frees a party weapon without removing it from the shared bag")
	hero.inventory.equip(&"weapon", &"willow_staff")
	await _action("pf_inventory")
	_check(not psx.player_locked, "Closing inventory restores field movement")
	hero.party.members[0].hp = 10
	hero.party.sync_health()
	await _action("pf_map")
	party_menu._magic(1)
	party_menu._targets(1, load("res://examples/rpg_2d/skill_mend.tres"))
	for child in party_menu.content.get_children():
		if child is Button and child.text == "Arin": child.pressed.emit(); break
	_check(hero.party.members[0].hp > 10 and hero.party.members[1].mp == 19, "Field magic heals its chosen target and spends the caster's MP")
	party_menu.close()
	hero.party.rest()
	hero.position = Vector2(80, 100)
	await _action("pf_interact")
	for frame in 100:
		if psx.rpg.ui != null and psx.rpg.ui.ready_for_input: break
		await process_frame
	_check(psx.rpg.battle != null and psx.rpg.ui.ready_for_input, "Actual nearby encounter interaction opens a battle")
	if psx.rpg.battle == null: quit(1); return
	var model: PSXRPGBattle = psx.rpg.battle
	var ui: CanvasLayer = psx.rpg.ui
	_check(root.gui_get_focus_owner() is Button and root.gui_get_focus_owner().text == "Attack", "Battle commands receive keyboard/gamepad focus")
	await _joy(JOY_BUTTON_A)
	_check(ui.selection == "targets" and ui.choices.get_child_count() == 3, "Gamepad confirm opens enemy target selection")
	await _joy(JOY_BUTTON_B)
	_check(ui.selection == "commands" and model.current == 0, "Gamepad cancel backs out without committing a turn")
	await _joy(JOY_BUTTON_A)
	await _joy(JOY_BUTTON_A)
	_check(model.current == 1 and root.gui_get_focus_owner().text == "Attack", "Target confirmation advances to the next party member")
	ui._magic()
	_check(ui.choices.get_child_count() == 3 and ui.choices.get_child(0).text.contains("Ember"), "Magic list shows learned spells and MP costs")
	ui.refresh()
	ui._items()
	_check(ui.choices.get_child_count() == 4, "Items menu reads the shared consumable bag")
	ui.refresh()
	# Drive button selections while letting the runtime resolve and animate turns.
	for iteration in 500:
		if model.phase == PSXRPGBattle.Phase.RESULT: break
		if model.phase == PSXRPGBattle.Phase.COMMAND:
			if ui.selection != "targets": ui.choices.get_child(0).pressed.emit()
			else: ui.choices.get_child(0).pressed.emit()
		await create_timer(0.04).timeout
	_check(model.outcome == "victory", "Real battle menu and timed action loop complete a battle")
	for frame in 30:
		if ui.result_panel != null: break
		await create_timer(0.05).timeout
	_check(ui.result_panel != null and root.gui_get_focus_owner().text == "Return to the field", "Victory shows its report with a focused return action")
	if ui.result_panel == null: quit(1); return
	await _joy(JOY_BUTTON_A)
	while psx.rpg.busy: await process_frame
	_check(not psx.player_locked and psx.get_flag(&"rpg:defeated:trial_0"), "Confirming victory returns to exploration and preserves the clear")
	hero.position = Vector2(42, 175)
	await _action("pf_interact")
	_check(psx.saves.menu.is_open, "RPG save crystal opens the existing slot browser")
	psx.saves.menu.choose_slot(1)
	_check(psx.saves.inspect_slot(1).status == "ready", "Slot menu saves party progress through its normal UI")
	psx.saves.menu.close()
	print("RPG UI checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)
func _action(name: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new(); event.action = name; event.pressed = pressed
		Input.parse_input_event(event); Input.flush_buffered_events()
		await process_frame
func _joy(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new(); event.button_index = button; event.pressed = pressed
		Input.parse_input_event(event); Input.flush_buffered_events()
		await process_frame
func _check(value: bool, description: String) -> void:
	checks += 1
	if value: print("PASS: ", description)
	else: failures += 1; push_error("FAIL: " + description)
