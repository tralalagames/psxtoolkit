@tool
extends VBoxContainer
const DESIGN = preload("res://addons/psx_toolkit/editor/ui.gd")
var host: EditorPlugin
var game: PSXGameDefinition
var tabs: TabContainer
var actions: GridContainer
var summary: Label
var status: Label
var items: Control
var map_editor: Control
var inventory: Control
var timeline: Control
var rhythm_editor: Control
var open_dialog: EditorFileDialog
func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var toolbar := HBoxContainer.new(); add_child(toolbar)
	var heading := Label.new(); heading.text = "PSX TOOLKIT / 0.13"; heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL; toolbar.add_child(heading)
	button(toolbar, "New game…", host._show_setup)
	button(toolbar, "Open game…", func(): open_dialog.popup_centered_ratio(0.65))
	button(toolbar, "Save toolkit changes", host._save_external_data)
	tabs = TabContainer.new(); tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL; add_child(tabs)
	var game_page := HBoxContainer.new(); game_page.name = "Game"; tabs.add_child(game_page)
	var scroll := ScrollContainer.new(); scroll.custom_minimum_size.x = 320; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; game_page.add_child(scroll)
	actions = GridContainer.new(); actions.columns = 2; actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL; actions.add_theme_constant_override("separation", 8); scroll.add_child(actions)
	summary = Label.new(); summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL; summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; summary.vertical_alignment = VERTICAL_ALIGNMENT_TOP; game_page.add_child(summary)
	items = preload("res://addons/psx_toolkit/editor/item_designer_visual.gd").new(); items.name = "Items"; tabs.add_child(items)
	items.item_saved.connect(func(_item): EditorInterface.get_resource_filesystem().scan())
	items.place_requested.connect(host._place_item)
	map_editor = preload("res://addons/psx_toolkit/editor/room_map_visual.gd").new(); map_editor.name = "Room Map"; map_editor.undo = host.get_undo_redo(); tabs.add_child(map_editor)
	inventory = preload("res://addons/psx_toolkit/editor/inventory_visual.gd").new(); inventory.name = "Inventory"; inventory.undo = host.get_undo_redo(); tabs.add_child(inventory)
	timeline = preload("res://addons/psx_toolkit/editor/timeline_visual.gd").new(); timeline.name = "Cutscenes"; timeline.undo = host.get_undo_redo(); tabs.add_child(timeline)
	rhythm_editor = preload("res://addons/psx_toolkit/editor/rhythm_visual.gd").new(); rhythm_editor.name = "Beat Chart"; rhythm_editor.undo = host.get_undo_redo(); tabs.add_child(rhythm_editor)
	status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(status)
	open_dialog = EditorFileDialog.new(); open_dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE; open_dialog.access = EditorFileDialog.ACCESS_RESOURCES; open_dialog.add_filter("*.tres ; Game definition"); open_dialog.file_selected.connect(func(path: String):
		var resource = load(path)
		if resource is PSXGameDefinition: host._activate_game(resource)
		else: status.text = "Choose the game.tres created by the setup wizard."
	); add_child(open_dialog)
	edit_game(game)
func edit_game(value: PSXGameDefinition) -> void:
	game = value
	if not is_node_ready(): return
	for child in actions.get_children(): actions.remove_child(child); child.queue_free()
	items.edit_game(game)
	tabs.set_tab_hidden(5,game == null or game.genre != "rhythm")
	if game != null and game.genre == "rhythm":
		var probe: Node = load(game.entry_scene).instantiate(); rhythm_editor.edit(probe.chart); probe.free()
	else: rhythm_editor.edit(null)
	for index in [1, 2, 3]: tabs.set_tab_hidden(index, game == null or (index == 2 and game.genre != "metroidvania") or (index == 3 and not game.inventory_enabled))
	if game == null:
		button(actions, "Create your first game", host._show_setup)
		summary.text = "Start with your game's genre.\n\nThe setup wizard creates a playable room, PlayerManager, cameras, controls, inventory and save support.\n\nThis workspace then shows the tools relevant to that game. Your scenes remain ordinary Godot scenes."
		return
	button(actions, "Open starting room", func(): host._open_game_room(game.entry_scene))
	button(actions, "Add room from game template", host._add_game_room)
	button(actions, "Select PlayerManager", host._select_player_manager)
	button(actions, "Edit game definition", func(): DESIGN.inspect_resource(game))
	button(actions, "Edit controls", func(): DESIGN.inspect_resource(load(game.content_folder + "/controls.tres")))
	button(actions, "Create / edit items", func(): tabs.current_tab = 1)
	if game.inventory_enabled: button(actions, "Design inventory", host._open_inventory_designer)
	if game.genre == "metroidvania":
		button(actions, "Design connected room map", func(): tabs.current_tab = 2)
		map_editor.edit(load(game.content_folder + "/world.tres"))
	if game.is_side() or game.genre == "platformer_3d": button(actions, "Edit world / routes", func(): DESIGN.inspect_resource(load(game.content_folder + "/world.tres")))
	if game.genre == "platformer_3d":
		button(actions, "Edit movement rail", func(): host._edit_rail("MovementRail"))
		button(actions, "Edit camera rail", func(): host._edit_rail("CameraRail"))
	if game.is_rpg() and game.genre != "tactics":
		button(actions, "Edit party / battle rules", func(): DESIGN.inspect_resource(load(game.content_folder + "/rpg_profile.tres")))
		if game.genre == "rpg_3d": button(actions, "Edit exploration camera spline", host._edit_rpg_camera)
	if game.genre in ["survival_horror", "action_rpg", "action_3d", "fps", "dungeon"]:
		button(actions, "Edit combat / camera settings", func(): DESIGN.inspect_resource(load(game.combat_profile_path())))
		if game.genre == "survival_horror": button(actions, "Edit fixed-camera zones", host._edit_horror_cameras)
	if game.genre in ["shmup", "brawler"]: button(actions, "Edit ship / combat rules" if game.genre == "shmup" else "Edit brawler combat rules", func(): DESIGN.inspect_resource(load(game.combat_profile_path())))
	if game.genre == "stealth_shooter": button(actions, "Edit crouch and focus aim", func(): DESIGN.inspect_resource(load(game.combat_profile_path())))
	if game.genre == "roam_platformer": button(actions, "Edit jumps, glide and field actions", func(): DESIGN.inspect_resource(load(game.combat_profile_path())))
	if game.genre == "tactics": button(actions,"Edit party / jobs / tactical rules",func(): DESIGN.inspect_resource(load(game.combat_profile_path())))
	if game.is_session():
		var caption: String = {"rhythm": "Edit rhythm timing", "vector_shmup": "Edit flight and weapon settings"}.get(game.genre, "Edit rail shooter rules")
		button(actions, caption, func(): DESIGN.inspect_resource(load(game.combat_profile_path())))
	if game.genre == "rhythm": button(actions,"Edit current beat chart",func():
		var room := EditorInterface.get_edited_scene_root()
		if room != null and room.get("chart") is PSXRhythmChart: rhythm_editor.edit(room.chart)
		tabs.current_tab = 5
	)
	if game.genre in ["rail_shooter_2d","rail_shooter_3d"]: button(actions,"Select camera path",func():
		var room := EditorInterface.get_edited_scene_root()
		if room != null and room.get_node_or_null("CameraPath") != null: EditorInterface.get_selection().clear(); EditorInterface.get_selection().add_node(room.get_node("CameraPath")); DESIGN.inspect_node(room.get_node("CameraPath")); EditorInterface.set_main_screen_editor("3D" if game.is_3d() else "2D")
	)
	button(actions, "Edit save slots", func(): DESIGN.inspect_resource(load(game.content_folder + "/save_profile.tres")))
	button(actions, "New cutscene", host._new_sequence)
	summary.text = "%s\n%s\n\n%s\n\n1. Select PlayerManager to set health, movement and starting inventory.\n2. Create items with icons and stats in Items.\n3. Edit your room in Godot's %s workspace.\n4. Press F5 to play.\n\nAdd rooms from this game's template to retain the player and camera setup. Shared settings apply to all generated rooms.\n\nInventory: %s\nResolution: 426 × 240" % [game.title, game.label(), game.folder, "3D" if game.is_3d() else "2D", "enabled" if game.inventory_enabled else "menu disabled"]
func button(parent: Node, text: String, action: Callable) -> void:
	var control := Button.new(); control.text = text; control.pressed.connect(action); parent.add_child(control)




