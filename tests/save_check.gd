extends SceneTree
var failures := 0
var checks := 0
var director: Node
var saves: Node
var actor: PSXAdventurePlayer
const ROOT := "user://psx-save-tests/"
const COURTYARD := "res://examples/adventure/courtyard.tscn"
const MOONWELL := "res://examples/adventure/moonwell.tscn"
const SANCTUARY := "res://examples/adventure/sanctuary.tscn"
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	director = root.get_node("PSX")
	saves = director.saves
	var args := OS.get_cmdline_user_args()
	saves.storage_root = ROOT + ("restart" if not args.is_empty() else str(Time.get_ticks_usec()))
	if "--read-session" in args:
		await _read_session()
		_finish()
		return
	await _room(COURTYARD)
	actor.health.maximum = 12
	actor.health.current = 5
	actor.inventory.grant(load("res://examples/adventure/shrine_key.tres"), 1)
	actor.inventory.grant(load("res://examples/adventure/coins.tres"), 122)
	actor.inventory.equip(&"weapon", &"greatsword")
	actor.inventory.equip(&"ability", &"spark")
	actor.inventory.consume(&"herb", 3)
	director.ability_order.assign([&"spark", &"bow"])
	director.set_flag(&"adventure_lever", true)
	director.set_flag(&"adventure_key_chest", true)
	director.set_flag(&"adventure_boss_defeated", true)
	director.set_flag(&"adventure_complete", true)
	director.granted_awards[&"adventure_key_chest"] = true
	saves.play_seconds = 3723
	if "--write-session" in args:
		_check(saves.save_slot(1, actor, "Chapter 1: Unlocked memories", true).ok, "Write a real disk save for a separate game process")
		_finish()
		return
	_check(saves.inspect_slot(1).status == "empty", "New slot is empty")
	_check(not saves.save_slot(0, actor, "").ok and not saves.save_slot(4, actor, "").ok, "Reject out-of-range slots")
	var shrine: Node = current_scene.get_node("MemoryShrine")
	actor.position = Vector2(40, 141)
	actor.facing = Vector2.UP
	actor.interaction.tick(0, {})
	_check(actor.interaction.target == shrine, "Save point participates in ordinary facing/range interactions")
	_check(actor.interaction.activate(), "Primary interaction opens the save point")
	var menu: CanvasLayer = saves.menu
	_check(menu.is_open and paused and director.player_locked and menu.mode == "save", "Save menu freezes the world and offers save slots")
	_check(menu.chapter == "Chapter 1: Shrine restored", "Save point selects its completed-chapter description")
	await process_frame
	await _key(KEY_DOWN)
	_check(menu.slot_buttons[1].has_focus(), "Keyboard arrows move between save cards")
	await _key(KEY_UP)
	await _joy(JOY_BUTTON_A)
	_check(menu.status.text == "Saved to memory 01.", "Gamepad confirm writes the focused empty slot")
	var info: Dictionary = saves.inspect_slot(1)
	_check(info.status == "ready" and info.data.health.current == 5 and info.data.health.maximum == 12, "Slot contains current and maximum health")
	_check(info.data.inventory.coins == 147 and info.data.catalog.has("shrine_key"), "Slot includes money and key-item definitions")
	_check(info.data.equipment.ability == "spark" and info.data.equipment.weapon == "greatsword", "Slot stores equipped weapon and ability")
	_check(info.data.inventory.herb == 0 and info.data.equipment.item == "herb", "Exhausted quick item remains selected in save data")
	var previous: String = FileAccess.get_file_as_string(saves.slot_path(1))
	menu.choose_slot(1)
	_check(menu.confirmation.visible and menu.confirm_no.has_focus(), "Occupied slot requires overwrite confirmation, defaulting to cancel")
	menu._cancel_confirm()
	_check(FileAccess.get_file_as_string(saves.slot_path(1)) == previous, "Cancelling overwrite preserves the file")
	_check(not saves.save_slot(1, actor, "Unconfirmed").ok, "Save API also rejects unconfirmed overwrites")
	menu.choose_slot(2)
	_check(saves.inspect_slot(2).status == "ready" and saves.inspect_slot(3).status == "empty", "Slots are independent")
	menu._mode("load")
	_check(menu.slot_buttons[2].disabled, "Empty slot cannot be loaded")
	menu.choose_slot(1)
	_check(menu.confirmation.visible, "Loading asks before replacing unsaved progress")
	menu._cancel_confirm()
	menu.close()
	_check(not paused and not director.player_locked, "Closing save menu restores gameplay")
	var profile: PSXSaveProfile = saves.profile.duplicate()
	profile.slot_count = 7
	saves.profile = profile
	saves.open_menu(actor, "Paging test")
	menu._page(2)
	_check(menu.slot_buttons.size() == 1 and menu.slot_buttons[0].get_meta("slot") == 7, "Configured extra slots are paged without losing their IDs")
	menu.close()
	saves.profile.slot_count = 3
	# Flush UI action edges through physics before entering the next room.
	for frame in 2: await physics_frame
	await director.enter_adventure_room(MOONWELL, _instant())
	actor = current_scene.get_node("Player")
	_check(actor.health.maximum == 12 and actor.health.current == 5, "Room transitions preserve upgraded maximum health")
	var pot: Node = current_scene.get_node("MoonPot")
	pot.drop_at(current_scene.get_node("MoonPlate").position)
	current_scene.get_node("MoonPlate").refresh()
	current_scene.get_node("MoonGate").refresh()
	await process_frame
	_check(director.get_flag(&"adventure_gate"), "Puzzle is solved before saving")
	actor.position = Vector2(40, 142)
	var puzzle_save: Dictionary = saves.save_slot(3, actor, "Chapter 1: Unlocked memories")
	_check(puzzle_save.ok, "Save solved puzzle and placed pot: " + str(puzzle_save))
	if not puzzle_save.ok: quit(1); return
	director.flags.clear()
	director.inventory.clear()
	director.item_catalog.clear()
	director.equipment_slots.clear()
	director.ability_order.clear()
	director.granted_awards.clear()
	saves.room_states.clear()
	var result: Dictionary = await saves.load_slot(3)
	_check(result.ok and current_scene.scene_file_path == MOONWELL, "Load returns to saved room from cleared session state")
	actor = current_scene.get_node("Player")
	_check(actor.health.maximum == 12 and actor.health.current == 5 and actor.position == Vector2(40, 142), "Load restores health and save-point position before reveal")
	_check(actor.checkpoint == actor.position, "Loaded position is the respawn checkpoint")
	_check(actor.inventory.count(&"coins") == 147 and actor.inventory.count(&"herb") == 0, "Load restores quantities without granting starter items twice")
	_check(actor.inventory.equipped(&"weapon").id == &"greatsword" and actor.inventory.equipped(&"ability").id == &"spark", "Restored loadout resolves to editable item behaviors")
	_check(actor.inventory.equipped(&"armor").id == &"tunic" and actor.inventory.equipped(&"item").id == &"herb", "Armor and empty consumable selection survive load")
	_check(director.ability_order == [&"spark", &"bow"], "Ability cycling order survives load")
	_check(current_scene.get_node("MoonPot").position == Vector2(196, 149) and current_scene.get_node("MoonPlate").pressed, "Placed puzzle object and pressure-plate state restore together")
	_check(current_scene.get_node("MoonGate").is_open and current_scene.get_node("MoonGate/Collision").disabled, "Solved gate restores open with no blocking collision")
	_check(not current_scene.get_node("KeyChest").can_interact(actor), "Opened key chest remains exhausted")
	_check(await director.give_item(load("res://examples/adventure/shrine_key.tres"), 1, &"adventure_key_chest"), "Once-only cutscene award remains recorded")
	_check(actor.inventory.count(&"shrine_key") == 1 and not director._item_busy, "Previously granted key is not awarded twice")
	await director.enter_adventure_room(SANCTUARY, _instant())
	await process_frame
	_check(current_scene.get_node_or_null("Warden") == null and not director.running, "Defeated boss stays defeated and completed victory cutscene does not replay")
	await director.enter_adventure_room(MOONWELL, _instant())
	actor = current_scene.get_node("Player")
	_check(current_scene.get_node("MoonPot").position == Vector2(196, 149), "Puzzle objects also persist across ordinary room revisits")
	# Ensure a transient pressure flag cannot reopen an unsolved gate without weight.
	director.set_flag(&"adventure_gate", false)
	current_scene.get_node("MoonPot").drop_at(Vector2(102, 149))
	director.set_flag(&"adventure_plate", true)
	current_scene.get_node("MoonPlate").refresh()
	current_scene.get_node("MoonGate").refresh()
	_check(not director.get_flag(&"adventure_plate") and not current_scene.get_node("MoonGate").is_open, "Stale pressure flags are recomputed from physical puzzle state")
	var original: Dictionary = saves.inspect_slot(1).data
	actor.health.current = 9
	_check(saves.save_slot(1, actor, "Chapter 2: The awakening", true).ok, "Confirmed overwrite succeeds")
	_check(FileAccess.file_exists(saves.slot_path(1) + ".bak"), "Overwrite keeps a previous-file backup")
	_write_raw(saves.slot_path(1), "broken file")
	info = saves.inspect_slot(1)
	_check(info.status == "ready" and info.backup and info.data.health.current == 5, "Corrupt primary offers the last valid backup")
	result = await saves.load_slot(1)
	actor = current_scene.get_node("Player")
	_check(result.ok and result.backup and actor.health.current == 5, "Backup actually restores a playable session")
	# Invalid saves are rejected before live progress is changed.
	var old_room := current_scene
	var old_inventory: Dictionary = director.inventory.duplicate()
	var invalid: Dictionary = original.duplicate(true)
	invalid.version = 99
	_write_data(saves.slot_path(2), invalid)
	result = await saves.load_slot(2)
	_check(not result.ok and current_scene == old_room and director.inventory == old_inventory, "Unsupported save version leaves the current session untouched")
	invalid = original.duplicate(true)
	invalid.room = "res://examples/adventure/no_such_room.tscn"
	_write_data(saves.slot_path(2), invalid)
	result = await saves.load_slot(2)
	_check(not result.ok and current_scene == old_room and not director.player_locked, "Missing room fails cleanly without losing progress or locking controls")
	invalid = original.duplicate(true)
	invalid.catalog.sword = "res://examples/adventure/no_such_item.tres"
	_write_data(saves.slot_path(2), invalid)
	result = await saves.load_slot(2)
	_check(not result.ok and director.inventory == old_inventory, "Missing item definition is reported before loading")
	invalid = original.duplicate(true)
	invalid.inventory.coins = -2
	_write_data(saves.slot_path(2), invalid)
	_check(saves.inspect_slot(2).status == "invalid", "Invalid quantities cannot be loaded")
	invalid = original.duplicate(true)
	invalid.health.current = 9999
	_write_data(saves.slot_path(2), invalid)
	_check(saves.inspect_slot(2).status == "invalid", "Invalid life totals cannot be loaded")
	invalid = original.duplicate(true)
	invalid.game_id = "another_game"
	_write_data(saves.slot_path(2), invalid)
	_check(saves.inspect_slot(2).status == "invalid", "Game IDs isolate save compatibility")
	var actual_root: String = saves.storage_root
	var blocked := actual_root.path_join("blocked")
	_write_raw(blocked, "This is a file, not a folder.")
	saves.storage_root = blocked
	_check(not saves.save_slot(1, actor, "Write failure", true).ok, "Unwritable storage returns a visible error")
	saves.storage_root = actual_root
	_check(saves.inspect_slot(3).status == "ready", "Failed writes leave unrelated saves intact")
	director.player_locked = true
	_check(not saves.open_menu(actor, ""), "Save point cannot interrupt another modal action")
	director.player_locked = false
	# Exercise the full UI load path, not just the storage API.
	_check(saves.open_menu(null, "", true), "Load menu can open without a player, as on a title screen")
	menu.choose_slot(3)
	menu._confirm()
	while saves.busy: await process_frame
	_check(current_scene.scene_file_path == MOONWELL and not menu.is_open and not paused and not director.player_locked, "Confirmed menu load restores a room and closes its persistent modal cleanly")
	saves.open_menu(current_scene.get_node("Player"), "Chapter 1")
	await _joy(JOY_BUTTON_B)
	_check(not menu.is_open and not paused, "Gamepad cancel closes the menu and resumes the world")
	var legacy := original.duplicate(true)
	legacy.version = 1
	legacy.erase("dimensions")
	_write_data(saves.slot_path(2), legacy)
	result = await saves.load_slot(2)
	_check(result.ok and current_scene.scene_file_path == legacy.room, "Version-1 2D saves still load after adding the 3D schema")
	var wrong_dimensions := legacy.duplicate(true)
	wrong_dimensions.version = 2
	wrong_dimensions.dimensions = 3
	wrong_dimensions.position.append(0)
	wrong_dimensions.facing.append(0)
	_check(not saves._prepare(wrong_dimensions).ok, "3D positions cannot be applied to a 2D player")
	_finish()

func _read_session() -> void:
	_check(director.inventory.is_empty(), "Separate game process starts with no in-memory inventory")
	var result: Dictionary = await saves.load_slot(1)
	_check(result.ok and current_scene.scene_file_path == COURTYARD, "Fresh process loads the saved room from disk")
	actor = current_scene.get_node("Player")
	_check(actor.health.current == 5 and actor.health.maximum == 12 and actor.inventory.count(&"coins") == 147, "Health and currency survive application restart")
	_check(actor.inventory.equipped(&"ability").id == &"spark" and actor.inventory.equipped(&"weapon").id == &"greatsword", "Equipment and ability survive application restart")
	_check(director.get_flag(&"adventure_complete") and director.get_flag(&"adventure_key_chest") and director.granted_awards.has("adventure_key_chest"), "Puzzle, boss and award progress survive application restart")

func _room(path: String) -> void:
	change_scene_to_file(path)
	await scene_changed
	await physics_frame
	actor = current_scene.get_node("Player")
func _instant() -> PSXTransition:
	var transition := PSXTransition.new()
	transition.duration = 0
	return transition
func _write_raw(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
func _write_data(path: String, data: Dictionary) -> void:
	var payload := JSON.stringify(data)
	_write_raw(path, JSON.stringify({"payload": payload, "checksum": payload.sha256_text()}))
func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
func _joy(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
func _check(value: bool, text: String) -> void:
	checks += 1
	if value: print("PASS: ", text)
	else:
		failures += 1
		push_error("FAIL: " + text)
func _finish() -> void:
	print("Save checks: %d passed, %d failed" % [checks - failures, failures])
	quit(0 if failures == 0 else 1)
