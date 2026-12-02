@tool
extends "res://addons/psx_toolkit/editor/workspace.gd"
const UI = preload("res://addons/psx_toolkit/editor/ui.gd")
const RESOURCE_PAGE = preload("res://addons/psx_toolkit/editor/resource_page.gd")
const NAV := [[0,"Overview","home","PROJECT"],[6,"Rooms","cube","PROJECT"],[2,"Connected map","map","PROJECT"],[7,"Player","person","PROJECT"],[8,"Controls","controls","PROJECT"],[1,"Items","sword","CONTENT"],[3,"Inventory layout","grid","CONTENT"],[4,"Cutscenes","film","CONTENT"],[9,"Game systems","settings","SYSTEMS"],[10,"Save points","save","SYSTEMS"],[5,"Beat chart","music","SYSTEMS"]]
var player_page: Control
var controls_page: Control
var saves_page: Control
var nav_buttons := {}
var title_label: Label
var breadcrumb: Label
var project_label: Label
var genre_label: Label
var overview: VBoxContainer
var rooms_grid: GridContainer
var _sidebar: PanelContainer
var _save_status: Label
var _built := false
var _overview_sidebar: VBoxContainer

func _ready() -> void:
	theme = UI.make_theme()
	super._ready()
	# Preserve the original page indices and editor references used by the plugin.
	var old_toolbar := get_child(0); remove_child(old_toolbar); old_toolbar.queue_free()
	var shell := HBoxContainer.new(); shell.size_flags_vertical = SIZE_EXPAND_FILL; shell.add_theme_constant_override("separation", 0); add_child(shell); move_child(shell, 0)
	shell.draw.connect(func(): shell.draw_rect(Rect2(Vector2.ZERO, shell.size), UI.BG))
	shell.resized.connect(shell.queue_redraw)
	var side := UI.panel(shell, 14); _sidebar = side.get_parent(); _sidebar.custom_minimum_size.x = 190 * UI.scale(); _sidebar.size_flags_horizontal = SIZE_FILL
	UI.label(side, "P×  PSX TOOLKIT", 19, UI.ACCENT)
	UI.label(side, "MAKE SOMETHING PLAYABLE", 9, UI.MUTED)
	side.add_child(HSeparator.new())
	project_label = UI.label(side, "Your next game", 14); project_label.clip_text = true
	genre_label = UI.label(side, "Choose a primer to begin", 11, UI.MUTED); genre_label.clip_text = true
	var nav_scroll := ScrollContainer.new(); nav_scroll.size_flags_vertical = SIZE_EXPAND_FILL; nav_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; side.add_child(nav_scroll)
	var nav := VBoxContainer.new(); nav.size_flags_horizontal = SIZE_EXPAND_FILL; nav.add_theme_constant_override("separation", 3); nav_scroll.add_child(nav)
	var group := ""
	for entry in NAV:
		if group != entry[3]: group = entry[3]; UI.label(nav, group, 10, UI.MUTED)
		var control := UI.button(nav, entry[1], entry[2], func(): navigate(entry[0]))
		control.alignment = HORIZONTAL_ALIGNMENT_LEFT; control.toggle_mode = true
		control.add_theme_stylebox_override("normal", UI.box(Color.TRANSPARENT, Color.TRANSPARENT, 8))
		nav_buttons[entry[0]] = control
	side.add_child(HSeparator.new())
	UI.button(side, "New game", "plus", host._show_setup)
	UI.button(side, "Open game", "folder", func(): open_dialog.popup_centered_ratio(0.65))
	UI.label(side, "PSX TOOLKIT  /  0.14", 10, UI.MUTED)
	var main := VBoxContainer.new(); main.size_flags_horizontal = SIZE_EXPAND_FILL; shell.add_child(main)
	var header := UI.panel(main, 18); var head_row := UI.toolbar(header)
	var titles := VBoxContainer.new(); titles.size_flags_horizontal = SIZE_EXPAND_FILL; titles.add_theme_constant_override("separation", 3); head_row.add_child(titles)
	breadcrumb = UI.label(titles, "PSX TOOLKIT / WORKSPACE", 10, UI.MUTED)
	title_label = UI.label(titles, "Overview", 23)
	_save_status = UI.label(head_row, "", 11, UI.MUTED)
	UI.button(head_row, "Expand toolkit / restore editor docks", "external", func(): EditorInterface.set_distraction_free_mode(not EditorInterface.is_distraction_free_mode_enabled()), true)
	UI.button(head_row, "Save toolkit changes", "save", save_workspace, false, true)
	var margin := MarginContainer.new(); margin.size_flags_vertical = SIZE_EXPAND_FILL
	for edge in ["left", "top", "right", "bottom"]: margin.add_theme_constant_override("margin_" + edge, roundi(18 * UI.scale()))
	main.add_child(margin); tabs.reparent(margin); tabs.tabs_visible = false
	status.reparent(main); status.autowrap_mode = TextServer.AUTOWRAP_OFF; status.clip_text = true; status.add_theme_font_size_override("font_size", roundi(11 * UI.scale())); status.custom_minimum_size.y = 25 * UI.scale()
	var rooms := _scroll_page("Rooms")
	var room_bar := UI.toolbar(rooms); UI.heading(room_bar, "Your world, room by room"); UI.spacer(room_bar)
	UI.button(room_bar, "Refresh rooms", "redo", _refresh_rooms, true)
	UI.button(room_bar, "Add room", "room-add", func(): host._add_game_room(); _refresh_rooms(), false, true)
	rooms_grid = GridContainer.new(); rooms_grid.columns = 3; rooms_grid.add_theme_constant_override("h_separation", 14); rooms_grid.add_theme_constant_override("v_separation", 14); rooms.add_child(rooms_grid)
	player_page = _resource_page("Player", "player")
	controls_page = _resource_page("Controls", "controls")
	var systems := _scroll_page("Game systems")
	UI.heading(systems, "Build on the defaults. Swap what you need.")
	UI.label(systems, "Configure the resources and native scene tools used by this game.", 12, UI.MUTED, true)
	actions.reparent(systems); actions.add_theme_constant_override("h_separation", 14); actions.add_theme_constant_override("v_separation", 14)
	summary.reparent(systems); summary.hide()
	saves_page = _resource_page("Save points", "saves")
	var game_page := tabs.get_tab_control(0)
	UI.clear(game_page)
	var overview_scroll := ScrollContainer.new(); overview_scroll.size_flags_horizontal = SIZE_EXPAND_FILL; overview_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; game_page.add_child(overview_scroll)
	overview = VBoxContainer.new(); overview.size_flags_horizontal = SIZE_EXPAND_FILL; overview.add_theme_constant_override("separation", 18 * UI.scale()); overview_scroll.add_child(overview)
	tabs.tab_changed.connect(_tab_changed); resized.connect(_responsive)
	_built = true
	edit_game(game)

func _scroll_page(caption: String) -> VBoxContainer:
	var scroll := ScrollContainer.new(); scroll.name = caption; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; tabs.add_child(scroll)
	var body := VBoxContainer.new(); body.size_flags_horizontal = SIZE_EXPAND_FILL; body.add_theme_constant_override("separation", roundi(18 * UI.scale())); scroll.add_child(body)
	return body

func _resource_page(caption: String, kind: String) -> Control:
	var page := RESOURCE_PAGE.new(); page.name = caption; page.mode = kind; page.host = host; tabs.add_child(page)
	return page

func navigate(index: int) -> void:
	if tabs.is_tab_hidden(index): return
	if index == 3 and game != null:
		var path := game.content_folder + "/inventory_layout.tres"
		if ResourceLoader.exists(path): inventory.edit(load(path))
	if index == 6: _refresh_rooms()
	if index == 7: player_page.refresh()
	if index == 8: controls_page.refresh()
	if index == 10: saves_page.refresh()
	tabs.current_tab = index; _tab_changed(index)

func _tab_changed(index: int) -> void:
	if not _built: return
	for entry in NAV:
		nav_buttons[entry[0]].set_pressed_no_signal(entry[0] == index)
		if entry[0] == index: title_label.text = entry[1]
	breadcrumb.text = (game.title.to_upper() if game != null else "PSX TOOLKIT") + " / WORKSPACE"
	status.text = "Hover or focus toolbar icons for help. Changes support the editor's Undo / Redo."
	_responsive()

func _responsive() -> void:
	if not _built: return
	var compact := size.x < 1000 * UI.scale()
	_sidebar.custom_minimum_size.x = (154 if compact else 190) * UI.scale()
	rooms_grid.columns = 2 if compact else 3
	actions.columns = 1 if size.x < 800 * UI.scale() else 2
	if is_instance_valid(_overview_sidebar): _overview_sidebar.visible = size.x >= 1150 * UI.scale()

func edit_game(value: PSXGameDefinition) -> void:
	super.edit_game(value)
	if not _built: return
	for page in [player_page, controls_page, saves_page]: page.edit_game(game)
	for index in [6, 7, 8, 9, 10]: tabs.set_tab_hidden(index, game == null)
	for index in nav_buttons: nav_buttons[index].visible = not tabs.is_tab_hidden(index)
	project_label.text = game.title if game != null else "Your next game"
	genre_label.text = game.label() if game != null else "Choose a primer to begin"
	_build_overview(); _refresh_rooms()
	if tabs.current_tab < 0 or tabs.is_tab_hidden(tabs.current_tab): tabs.current_tab = 0
	_tab_changed(tabs.current_tab)

func _build_overview() -> void:
	UI.clear(overview)
	_overview_sidebar = null
	var content: VBoxContainer = overview
	var sidebar: VBoxContainer
	if game != null:
		var columns := HBoxContainer.new(); overview.add_child(columns)
		content = VBoxContainer.new(); content.size_flags_horizontal = SIZE_EXPAND_FILL; content.add_theme_constant_override("separation", 18 * UI.scale()); columns.add_child(content)
		sidebar = VBoxContainer.new(); sidebar.custom_minimum_size.x = 245 * UI.scale(); columns.add_child(sidebar)
		_overview_sidebar = sidebar
	var hero := UI.panel(content, 20)
	var hero_panel := hero.get_parent(); hero_panel.custom_minimum_size.y = 260 * UI.scale()
	var artwork := UI.picture(hero_panel, PSXGameDefinition.GENRES.find(game.genre) if game != null else -1, 0); hero_panel.move_child(artwork, 0)
	var gradient := Gradient.new(); gradient.set_color(0, Color("171b20f5")); gradient.set_color(1, Color("171b2044"))
	var fade := GradientTexture2D.new(); fade.gradient = gradient; fade.fill_from = Vector2.ZERO; fade.fill_to = Vector2(1, 0)
	var shade := TextureRect.new(); shade.texture = fade; shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; hero_panel.add_child(shade); hero_panel.move_child(shade, 1)
	UI.label(hero, "YOUR NEXT ADVENTURE", 10, UI.ACCENT)
	UI.label(hero, game.title if game != null else "Make something playable.", 27)
	UI.label(hero, game.label() + " · 426 × 240" if game != null else "Choose a primer. Build a room. Make it yours.", 13, UI.MUTED, true)
	var row := UI.toolbar(hero)
	UI.button(row, "Continue building" if game != null else "Create your first game", "cube", func():
		if game == null: host._show_setup()
		else: host._open_game_room(game.entry_scene)
	, false, true)
	if game != null: UI.button(row, "Playtest", "play", func(): EditorInterface.play_custom_scene(game.entry_scene))
	if game == null: return
	var quick := HBoxContainer.new(); content.add_child(quick)
	for entry in [["Tell a story", "film", 4], ["Create an item", "sword", 1], ["Tune your player", "person", 7]]:
		var card := UI.panel(quick, 18)
		UI.button(card, entry[0], entry[1], func(): navigate(entry[2])).custom_minimum_size.y = 48 * UI.scale()
	var foundation := UI.panel(sidebar, 18)
	UI.heading(foundation, "Game foundation")
	UI.picture(foundation, PSXGameDefinition.GENRES.find(game.genre), 125)
	UI.label(foundation, "Starting room: " + game.entry_scene.get_file() + "\nInventory: " + ("enabled" if game.inventory_enabled else "disabled") + "\n" + game.folder, 12, UI.MUTED, true)
	UI.button(foundation, "Configure game systems", "settings", func(): navigate(9))
	var links := UI.panel(content, 18); UI.heading(links, "Your game")
	UI.button(links, "Open starting room", "cube", func(): host._open_game_room(game.entry_scene))
	if game.inventory_enabled: UI.button(links, "Design inventory", "grid", func(): navigate(3))
	UI.button(links, "Edit controls", "controls", func(): navigate(8))

func _room_files(folder: String, result: Array[String]) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"): result.append(folder.path_join(file))
	for directory in DirAccess.get_directories_at(folder):
		if not directory.begins_with("."): _room_files(folder.path_join(directory), result)

func _refresh_rooms() -> void:
	if rooms_grid == null: return
	UI.clear(rooms_grid)
	if game == null: return
	var paths: Array[String] = []
	if DirAccess.dir_exists_absolute(game.folder): _room_files(game.folder, paths)
	paths.sort()
	for path in paths:
		var card := UI.panel(rooms_grid, 12)
		var image := TextureRect.new(); image.texture = UI.icon("cube"); image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; image.custom_minimum_size = Vector2(140, 100) * UI.scale(); card.add_child(image)
		EditorInterface.get_resource_previewer().queue_resource_preview(path, self, "_room_thumbnail", weakref(image))
		var name_label := UI.heading(card, path.get_file().get_basename().capitalize()); name_label.clip_text = true
		UI.label(card, "Starting room" if path == game.entry_scene else "Room scene", 11, UI.ACCENT if path == game.entry_scene else UI.MUTED)
		UI.button(card, "Open room", "external", func(): host._open_game_room(path))

func _room_thumbnail(_path: String, texture: Texture2D, _small: Texture2D, reference: WeakRef) -> void:
	var target = reference.get_ref()
	if is_instance_valid(target) and texture != null: target.texture = texture

func save_workspace() -> void:
	var ok := true
	for page in [player_page, controls_page, saves_page]:
		if page.resource != null: ok = page.save() and ok
	if not ok: status.text = "Some settings need attention. Review Player / Controls / Save points."; return
	host._save_external_data(); _save_status.text = "✓ Saved"
	get_tree().create_timer(3).timeout.connect(func(): if is_instance_valid(_save_status): _save_status.text = "")
	status.text = "Toolkit resources saved. Save your room scenes separately with Ctrl+S."

func save_page_resources() -> void:
	if not _built: return
	for page in [player_page, controls_page, saves_page]:
		if page.dirty: page.save()

func button(parent: Node, caption: String, action: Callable) -> void:
	var key := "settings"
	if "room" in caption.to_lower(): key = "cube"
	if "camera" in caption.to_lower(): key = "camera"
	if "party" in caption.to_lower(): key = "person"
	if "controls" in caption.to_lower(): key = "controls"
	if "save" in caption.to_lower(): key = "save"
	if "cutscene" in caption.to_lower(): key = "film"
	var control := UI.button(parent, caption, key, action)
	control.size_flags_horizontal = SIZE_EXPAND_FILL; control.custom_minimum_size.y = 58 * UI.scale()
	control.clip_text = true; control.alignment = HORIZONTAL_ALIGNMENT_LEFT
