extends SceneTree
var failures := 0
var checks := 0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	for preset in PSXInventoryLayout.Preset.values():
		var layout := PSXInventoryLayout.create(preset)
		_check(layout.validate().is_empty(), "Inventory preset %d fits 426 x 240" % preset)
	change_scene_to_file("res://examples/adventure/courtyard.tscn")
	await scene_changed
	await physics_frame
	var actor: PSXAdventurePlayer = current_scene.get_node("Player")
	var director := root.get_node("PSX")
	var ui: Node
	for child in current_scene.get_children():
		if child.get_script() == load("res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd"): ui = child
	_check(ui != null and not ui.screen.visible, "Inventory remains optional and closed during play")
	var event := InputEventAction.new()
	event.action = &"adv_inventory"
	event.pressed = true
	ui._input(event)
	await process_frame
	var view: PSXInventoryView = ui.view
	_check(ui.screen.visible and director.player_locked, "Opening visual inventory pauses player and enemy actions")
	_check(view.panels.size() == 6 and view.layout.canvas_size == Vector2i(426, 240), "Runtime consumes the generated widescreen layout")
	_check(view.items_for(view.layout.sections[0]).size() == 3, "Gear grid includes spare weapons and armor")
	_check(view.items_for(view.layout.sections[1]).size() == 2 and view.items_for(view.layout.sections[2]).size() == 2, "Consumables/ammo and abilities use separate filtered grids")
	var start := actor.position
	Input.action_press("adv_right")
	for frame in 5: await physics_frame
	Input.action_release("adv_right")
	_check(actor.position == start, "Menu movement cannot move the player behind inventory")
	var heavy: Button
	for button in view.slot_buttons:
		var item: PSXItem = button.get_meta("item") if button.has_meta("item") else null
		if item != null and item.id == &"greatsword": heavy = button; break
	heavy.pressed.emit()
	_check(actor.inventory.equipped(&"weapon").id == &"greatsword", "Selecting a weapon icon equips through the inventory adapter")
	_check(view.selected.id == &"greatsword", "Selected item stays visible in the detail panel after equip")
	var counts: Dictionary = director.inventory.duplicate()
	for button in view.slot_buttons:
		var item: PSXItem = button.get_meta("item") if button.has_meta("item") else null
		if item != null and item.id == &"herb": button.pressed.emit(); break
	_check(director.inventory == counts, "Equipping a consumable does not consume it")
	var compact := view.layout.duplicate(true) as PSXInventoryLayout
	compact.sections[0].slot_count = 1
	compact.sections[0].columns = 1
	view.layout = compact
	view.rebuild()
	_check(view.pages[0] == 0, "Small section starts on its first page")
	var next: Button
	for button in view.panels[0].find_children("*", "Button", true, false):
		if button.text == ">": next = button
	next.pressed.emit()
	_check(view.pages[0] == 1 and view.slot_buttons[0].get_meta("item").id == &"tunic", "Paging makes overflow items reachable")
	view.interactive = false
	view.rebuild()
	_check(view.slot_buttons[0].mouse_filter == Control.MOUSE_FILTER_IGNORE and view.slot_buttons[0].focus_mode == Control.FOCUS_NONE, "Designer preview cannot equip or consume inventory items")
	compact.sections[0].position = Vector2i(425, 239)
	_check(not compact.validate().is_empty(), "Layouts report sections outside the canvas")
	ui._input(event)
	_check(not ui.screen.visible and not director.player_locked, "Closing inventory restores gameplay input")
	for frame in 3: await physics_frame
	_check(actor.combat.damage == 2, "Chosen visual equipment changes the live combat component")
	print("Inventory checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)
func _check(value: bool, text: String) -> void:
	checks += 1
	if value: print("PASS: ", text)
	else:
		failures += 1
		push_error("FAIL: " + text)
