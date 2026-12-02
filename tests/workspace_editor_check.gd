@tool
extends Node
var host: EditorPlugin
var plugin: EditorPlugin
var failures := 0
func _ready() -> void: _run.call_deferred()
func _run() -> void:
	for frame in 120: await get_tree().process_frame
	for node in get_tree().root.find_children("*", "EditorPlugin", true, false):
		if node.get_script() == load("res://addons/psx_toolkit/editor/plugin.gd"): plugin = node; break
	_check(plugin != null, "Toolkit registers as an editor plugin")
	if plugin == null: get_tree().quit(1); return
	_check(plugin._has_main_screen() and plugin._get_plugin_name() == "PSX Toolkit", "Toolkit is a main workspace beside Godot's native views")
	_check(plugin._dock_panel == null and plugin._workspace.tabs.get_tab_count() == 11, "Large workspace replaces the Inspector sidebar")
	if plugin._wizard.visible:
		_check(plugin._wizard.size.y <= 680 and plugin._wizard.get_ok_button().get_global_rect().end.y <= plugin._wizard.size.y, "First-start popup keeps its height bounded and Create game visible")
	EditorInterface.get_base_control().get_window().size = Vector2i(1560, 1000)
	EditorInterface.get_base_control().get_window().position = DisplayServer.screen_get_usable_rect().position + Vector2i(40, 40)
	_wizard_embed()
	plugin._show_setup(); await capture("wizard")
	var wizard: Node = plugin._wizard
	await _check_wizard_sizes(wizard)
	var roam_index := PSXGameDefinition.GENRES.find("roam_platformer")
	wizard.genre.select(roam_index); wizard._defaults(roam_index)
	_check(wizard._is_3d(roam_index) and wizard.capture.visible and wizard.capture.button_pressed, "Free-roaming platformer has a 3D card and optional capture control")
	wizard.genre.select(3); wizard._defaults(3)
	_check(wizard.combat_row.visible and not wizard.formation.visible, "Metroidvania wizard shows relevant attacks and camera options")
	wizard.title_input.text = "Editor Castle"; wizard.folder_input.text = "res://games/editor_castle_" + str(Time.get_ticks_usec())
	wizard.examples.button_pressed = true
	wizard._submit()
	for frame in 12: await get_tree().process_frame
	var game: PSXGameDefinition = plugin._game
	_check(game != null and game.genre == "metroidvania", "Wizard creates and activates its selected genre")
	_check(ProjectSettings.get_setting("application/run/main_scene") == game.entry_scene and ProjectSettings.get_setting("psx_toolkit/game") == game.resource_path, "Wizard persists the game and playable main scene")
	plugin._select_player_manager()
	var room := EditorInterface.get_edited_scene_root()
	var manager := room.get_node("PlayerManager") as PSXPlayerManager
	_check(EditorInterface.get_inspector().get_edited_object() == manager, "PlayerManager shortcut selects the configurable room node")
	manager.set("maximum_health", 28); manager.set("starting_health", 16); manager.set("jump_height", 55.0); plugin._save_external_data()
	var persisted: PSXPlayerSettings = ResourceLoader.load(game.player_settings.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	_check(persisted.maximum_health == 28 and persisted.starting_health == 16 and persisted.jump_height == 55, "Manager Inspector edits persist to the game's shared player settings")
	await capture("player-manager", false)
	var workspace: Node = plugin._workspace
	EditorInterface.set_main_screen_editor("PSX Toolkit")
	workspace.tabs.current_tab = 0
	_check(not workspace.tabs.is_tab_hidden(2) and not workspace.tabs.is_tab_hidden(3), "Metroidvania context exposes Room Map and Inventory")
	var captions := []
	for child in workspace.actions.get_children():
		if child is Button: captions.append(child.text)
	_check(not captions.has("Edit fixed-camera zones") and not captions.has("Edit party / battle rules"), "Game actions omit irrelevant horror and RPG tools")
	await capture("game")
	var items: Node = workspace.items; workspace.tabs.current_tab = 1
	items._new(); items.fields.id.text = "editor_tonic"; items.fields.name.text = "Moon Tonic"; items.fields.type.select(4); items.fields.type.item_selected.emit(4)
	_check(items.fields.has("effect") and items.fields.has("amount") and not items.fields.has("attack"), "Consumable form shows use and amount instead of weapon stats")
	items.fields.amount.value = 9; items.fields.icon.text = "res://addons/psx_toolkit/primers/action_adventure/art/herb.svg"; items._preview_icon(); items._save()
	var item: PSXItem = load(items.editing_path)
	_check(item.icon != null and item.behavior is PSXAdventureHealAction and item.behavior.healing == 9, "Item form saves the selected icon and heal behavior")
	items.quantity.value = 3; items._starting()
	_check(game.player_settings.starting_items.has(item) and game.player_settings.starting_quantities.back() == 3, "Item form updates PlayerManager starting inventory")
	await capture("items")
	if DisplayServer.get_name() != "headless": _check(items.fields.name.size.y > 20 and items.form.get_parent().size.y > 300, "Item fields have usable visible space in the workspace")
	plugin._place_item(item)
	var pickup := room.get_node_or_null("EditorTonicPickup")
	_check(pickup != null and pickup.owner == room and pickup.item == item, "Place pickup creates an owned, configured room object")
	var history: UndoRedo = plugin.get_undo_redo().get_history_undo_redo(plugin.get_undo_redo().get_object_history_id(room))
	history.undo(); _check(pickup.get_parent() == null, "Pickup placement supports undo")
	history.redo(); _check(pickup.get_parent() == room and pickup.owner == room, "Pickup placement supports redo with scene ownership")
	var map: Node = workspace.map_editor; var entry: PSXStageNode = map.world.nodes[0]; var old := entry.map_position
	map._moved(entry, old, old + Vector2i(1, 0)); _check(entry.map_position == old + Vector2i(1, 0), "Map dragging changes grid placement")
	var map_history: UndoRedo = plugin.get_undo_redo().get_history_undo_redo(plugin.get_undo_redo().get_object_history_id(entry)); map_history.undo(); _check(entry.map_position == old, "Room-map dragging supports undo")
	EditorInterface.set_main_screen_editor("PSX Toolkit"); workspace.tabs.current_tab = 2; await capture("room-map")
	plugin._open_inventory_designer(); await capture("inventory")
	await _check_visual_workspace(workspace, game)
	items._new(); items.fields.type.select(3); items.fields.type.item_selected.emit(3)
	_check(items.fields.has("defense") and not items.fields.has("attack") and not items.fields.has("amount"), "Armor form exposes defense without unrelated stats")
	var horror := PSXGameDefinition.new(); horror.genre = "survival_horror"; horror.folder = game.folder; horror.content_folder = game.content_folder; horror.player_settings = game.player_settings
	# Context filtering is independent of a generated game's data files.
	workspace.items.game = null
	wizard.genre.select(7); wizard._defaults(7)
	_check(not wizard.combat_row.visible and wizard.camera.item_count == 2 and not wizard.formation.visible, "Horror setup offers its two combat cameras without platformer/RPG fields")
	wizard.genre.select(6); wizard._defaults(6)
	_check(wizard.formation.visible and wizard.formation.item_count == 4, "3D RPG setup includes the mobile arena presentation")
	wizard.genre.select(9); wizard._defaults(9)
	_check(wizard.camera.get_item_text(0).contains("First-person") and not wizard.formation.visible and not wizard.combat_row.visible, "FPS wizard offers its first-person camera without unrelated RPG or platformer options")
	wizard.title_input.text = "Editor FPS"; wizard.folder_input.text = "res://games/editor_fps_" + str(Time.get_ticks_usec()); wizard.examples.button_pressed = false; wizard._submit()
	for frame in 12: await get_tree().process_frame
	_check(plugin._game.genre == "fps" and EditorInterface.get_edited_scene_root().get_node("Player") is PSXFPSPlayer, "Wizard creates a playable first-person room with the FPS player")
	workspace.tabs.current_tab = 1; workspace.items._new(); workspace.items.fields.type.select(2); workspace.items.fields.type.item_selected.emit(2)
	_check(workspace.items.fields.has("magazine") and workspace.items.fields.has("reload_seconds") and workspace.items.fields.has("ammo"), "FPS item form exposes magazine, reload and reserve-ammo settings")
	await capture("fps-item-designer")
	for index in [10, 11, 12]:
		wizard.genre.select(index); wizard._defaults(index)
		_check(not wizard.formation.visible and not wizard.combat_row.visible, PSXGameDefinition.GENRES[index] + " hides unrelated setup options")
		if index == 10: _check(wizard.camera.item_count == 2, "Shooter wizard offers horizontal and vertical scrolling")
		wizard.title_input.text = PSXGameDefinition.TITLES[index]; wizard.folder_input.text = "res://games/new_primer_%d_%d" % [index, Time.get_ticks_usec()]; wizard.examples.button_pressed = false; wizard._submit()
		for frame in 12: await get_tree().process_frame
		_check(plugin._game.genre == PSXGameDefinition.GENRES[index] and EditorInterface.get_edited_scene_root().get_node_or_null("PlayerManager") != null, "Wizard builds " + PSXGameDefinition.TITLES[index])
		workspace.tabs.current_tab = 1; workspace.items._new(); workspace.items.fields.type.select(2); workspace.items.fields.type.item_selected.emit(2)
		if index == 12:
			_check(workspace.items.fields.has("stamina_cost") and not workspace.items.fields.has("ammo"), "Dungeon item form shows melee settings")
			workspace.items.fields.type.select(5); workspace.items.fields.type.item_selected.emit(5)
			_check(workspace.items.fields.has("mana_cost") and not workspace.items.fields.has("stamina_cost"), "Dungeon ability form shows mana settings")
		await capture("primer-" + PSXGameDefinition.GENRES[index])
	_check(plugin._get_plugin_icon() != null, "Workspace supplies an editor icon")
	for index in [13,14,15,16]:
		wizard.genre.select(index); wizard._defaults(index)
		_check(not wizard.formation.visible and not wizard.combat_row.visible,PSXGameDefinition.GENRES[index]+" hides unrelated formation and platformer options")
		if index in [14,15]: _check(wizard.camera.item_count==2 and not wizard.inventory.button_pressed,"Rail wizard offers light-gun and flight presets")
		wizard.title_input.text=PSXGameDefinition.TITLES[index]; wizard.folder_input.text="res://games/session_%d_%d" % [index,Time.get_ticks_usec()]; wizard.examples.button_pressed=false; wizard._submit()
		for frame in 12: await get_tree().process_frame
		_check(plugin._game.genre==PSXGameDefinition.GENRES[index] and EditorInterface.get_edited_scene_root().get_node_or_null("PlayerManager")!=null,"Wizard builds "+PSXGameDefinition.TITLES[index])
		if index in [14,15]:
			var example: Node=load(plugin._game.content_folder+"/route.tscn").instantiate(); _check(example.targets.size()==9,"Editor builder preserves all nine authored rail targets"); example.free()
		if index==13: _check(workspace.items.LIB.types(plugin._game).has("Weapon"),"Tactical item designer reuses RPG equipment types")
		else: _check(not workspace.items.LIB.types(plugin._game).has("Weapon") and not workspace.items.place_button.visible,"Score-based primers hide unsupported equipment and physical pickup placement")
		if index==16:
			var chart_editor: Node=workspace.rhythm_editor; var chart: PSXRhythmChart=chart_editor.chart
			_check(not workspace.tabs.is_tab_hidden(5) and not chart.resource_path.is_empty() and chart.notes.is_empty(),"Rhythm wizard provides an editable persistent blank chart")
			chart_editor.hold.value=1; chart_editor.edit_note(0,4,false); _check(chart.notes.size()==1 and chart.notes[0].duration==1,"Beat chart places hold notes")
			var chart_history: UndoRedo=plugin.get_undo_redo().get_history_undo_redo(plugin.get_undo_redo().get_object_history_id(chart)); chart_history.undo(); _check(chart.notes.is_empty(),"Beat chart note placement supports undo"); chart_history.redo()
			chart_editor.move_note(0,2,6); _check(chart.notes[0].lane==2 and chart.notes[0].beat==6,"Beat chart dragging moves lane and beat")
			chart_editor.change_property("bpm",128.0); _check(chart.bpm==128,"Beat chart edits tempo"); chart_editor.save_chart()
			var disk: PSXRhythmChart=ResourceLoader.load(chart.resource_path,"",ResourceLoader.CACHE_MODE_IGNORE); _check(disk.notes.size()==1 and disk.notes[0].lane==2 and disk.bpm==128,"Beat chart saves authored notes and tempo to disk")
			workspace.tabs.current_tab=5; await capture("rhythm-chart-editor")
			var alternate: PSXRhythmChart=chart.duplicate(true); chart_editor.edit(alternate); chart_history.undo(); _check(chart.bpm!=alternate.bpm,"Undo remains attached to its original chart after switching charts"); chart_editor.edit(chart)
	print("Workspace editor checks: ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)
func _check_wizard_sizes(wizard: Window) -> void:
	for index in PSXGameDefinition.GENRES.size():
		wizard.hide(); wizard.genre.select(index); wizard._defaults(index)
		wizard.popup_centered(Vector2i(560, 360))
		for frame in 8: await get_tree().process_frame
		var footer: Rect2 = wizard.get_ok_button().get_global_rect()
		_check(wizard.size.x <= 560 and wizard.size.y <= 360 and footer.position.y >= 0 and footer.end.y <= 360, PSXGameDefinition.GENRES[index] + " wizard stays compact with accessible action buttons")
	var scroll: ScrollContainer = wizard.form_scroll
	_check(scroll.get_v_scroll_bar().max_value > scroll.size.y, "Overflowing setup fields scroll independently of the buttons")
	wizard.status.text = "A longer validation message. ".repeat(80)
	for frame in 8: await get_tree().process_frame
	_check(wizard.size.y <= 360, "Long wrapped messages cannot grow the dialog")
	await capture("wizard-small")
	wizard.hide(); wizard._defaults(0)
	plugin._show_setup()
	for frame in 8: await get_tree().process_frame
	_check(wizard.size.y <= 680, "Reopening resets the preferred size without repeated resizing")

func _check_visual_workspace(workspace: Node, game: PSXGameDefinition) -> void:
	_check(not workspace.tabs.tabs_visible and workspace.nav_buttons.size() == 11, "Grouped navigation replaces the tab row without removing editor pages")
	_check(plugin._wizard.card_buttons.size() == PSXGameDefinition.GENRES.size() and plugin._wizard.card_buttons[13].get_child_count() > 0, "Every genre has a visual setup card")
	var player: Node = workspace.player_page
	var original: int = game.player_settings.maximum_health
	player.change({"maximum_health": original + 2})
	var undo: UndoRedo = plugin.get_undo_redo().get_history_undo_redo(plugin.get_undo_redo().get_object_history_id(game.player_settings))
	_check(game.player_settings.maximum_health == original + 2, "Player workspace edits the shared settings")
	undo.undo(); _check(game.player_settings.maximum_health == original, "Player workspace edits support undo")
	var controls: Node = workspace.controls_page
	var item: PSXAdventureBinding
	var ability: PSXAdventureBinding
	for binding in controls.resource.bindings:
		if str(binding.action).ends_with("_item"): item = binding
		if str(binding.action).ends_with("_ability"): ability = binding
	var original_item: int = item.button; var original_ability: int = ability.button
	controls.swap_buttons(item, ability)
	_check(item.button == original_ability and ability.button == original_item, "Controls workspace swaps item and ability buttons")
	var input_history: UndoRedo = plugin.get_undo_redo().get_history_undo_redo(plugin.get_undo_redo().get_object_history_id(controls.resource))
	input_history.undo(); _check(item.button == original_item and ability.button == original_ability, "Control swaps support undo")
	controls._listen(item, "key")
	var original_key: int = item.key
	var key_event := InputEventKey.new(); key_event.physical_keycode = KEY_P; key_event.keycode = KEY_P; key_event.pressed = true
	controls._capture_dialog.window_input.emit(key_event)
	_check(item.key == KEY_P and not controls._capture_dialog.visible, "Native binding dialog captures keyboard input and closes")
	input_history.undo(); _check(item.key == original_key and controls.dirty, "Undo after a binding edit marks the profile unsaved")
	workspace.saves_page.change({"slot_count": 4}); workspace.save_workspace()
	var disk: PSXSaveProfile = ResourceLoader.load(workspace.saves_page.resource.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	_check(disk.slot_count == 4, "Save-point workspace persists real slot configuration")
	EditorInterface.set_distraction_free_mode(true)
	for index in [0, 6, 7, 8, 9, 10, 1, 3, 2]:
		workspace.navigate(index)
		await capture("design-" + str(index))
	plugin._open_timeline_demo()
	EditorInterface.set_distraction_free_mode(true)
	workspace.timeline._select_clip(2)
	await capture("design-cutscenes")
	_check(workspace.timeline._room_chips.get_child_count() >= 4, "Cinematic room strip uses visual segment controls")
	var seq: PSXSequence = workspace.timeline.sequence
	workspace.timeline._add_segment()
	var count: int = seq.segments.size()
	workspace.timeline._confirmed_remove()
	_check(seq.segments.size() == count - 1, "Visual timeline removal preserves the authoring operation")
	var sequence_history: UndoRedo = plugin.get_undo_redo().get_history_undo_redo(plugin.get_undo_redo().get_object_history_id(seq))
	sequence_history.undo(); _check(seq.segments.size() == count, "Visual timeline removal supports undo")
	sequence_history.undo()
	plugin._show_setup(); plugin._wizard._advance(); await capture("design-wizard-options")
	plugin._wizard._advance(); await capture("design-wizard-review"); plugin._wizard.hide()
	EditorInterface.set_distraction_free_mode(false)
	workspace.tabs.current_tab = 1
func _wizard_embed() -> void:
	plugin._wizard.hide()
	# Embed the test dialog so viewport captures include it on any monitor layout.
	EditorInterface.get_base_control().get_window().gui_embed_subwindows = true
func capture(title: String, main_screen := true) -> void:
	if not ProjectSettings.get_setting("psx_tests/capture", false): return
	if main_screen and title != "wizard": EditorInterface.set_main_screen_editor("PSX Toolkit")
	while EditorInterface.get_resource_filesystem().is_scanning(): await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	RenderingServer.force_draw(true)
	DirAccess.make_dir_recursive_absolute("res://captures")
	var error := EditorInterface.get_base_control().get_viewport().get_texture().get_image().save_png("res://captures/" + title + ".png")
	_check(error == OK, "Captured " + title)
func _check(value: bool, text: String) -> void:
	if value: print("PASS: ", text)
	else: failures += 1; push_error("FAIL: " + text)
