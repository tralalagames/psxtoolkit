@tool
extends EditorPlugin
const DESIGN = preload("res://addons/psx_toolkit/editor/ui.gd")

const ADVENTURE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
const SIDE = preload("res://addons/psx_toolkit/editor/side_builder.gd")
const RAIL = preload("res://addons/psx_toolkit/editor/rail_builder.gd")
const RPG = preload("res://addons/psx_toolkit/editor/rpg_builder.gd")
const HORROR = preload("res://addons/psx_toolkit/editor/horror_builder.gd")
const ACTION_3D = preload("res://addons/psx_toolkit/editor/action_3d_builder.gd")
const BUILDER = preload("res://addons/psx_toolkit/editor/room_builder.gd")
const INVENTORY_EDITOR = preload("res://addons/psx_toolkit/editor/inventory_editor.gd")
const EDITOR = preload("res://addons/psx_toolkit/editor/timeline_editor.gd")
const DIRECTOR_PATH = "res://addons/psx_toolkit/runtime/director.gd"
var _dock: VBoxContainer
var _dock_panel: EditorDock
var _timeline: VBoxContainer
var _inventory_editor: VBoxContainer
var _status: Label
var _preset: OptionButton
var _primer_folder := "res://examples/adventure"
var _workspace: Control
var _wizard: ConfirmationDialog
var _game: PSXGameDefinition

func _enter_tree() -> void:
	if not ProjectSettings.has_setting("autoload/PSX"):
		add_autoload_singleton("PSX", DIRECTOR_PATH)
	elif ProjectSettings.get_setting("autoload/PSX") != "*" + DIRECTOR_PATH:
		push_error("PSX Toolkit: another autoload already uses the name PSX.")
		return
	_build_workspace()

func _exit_tree() -> void:
	_save_external_data()
	if is_instance_valid(_workspace): _workspace.queue_free()
	if is_instance_valid(_wizard): _wizard.queue_free()
	# Keep the runtime autoload: exported games and authored rooms still need it.

func _handles(object: Object) -> bool:
	return object is PSXSequence or object is PSXInventoryLayout or object is PSXRhythmChart

func _edit(object: Object) -> void:
	if object is PSXRhythmChart and is_instance_valid(_workspace):
		_workspace.rhythm_editor.edit(object); _workspace.tabs.set_tab_hidden(5,false); _workspace.tabs.current_tab = 5; EditorInterface.set_main_screen_editor("PSX Toolkit")
	if object is PSXInventoryLayout and is_instance_valid(_inventory_editor):
		if _inventory_editor.layout != object: _inventory_editor.edit(object)
		if is_instance_valid(_workspace): _workspace.tabs.set_tab_hidden(3, false); _workspace.tabs.current_tab = 3; EditorInterface.set_main_screen_editor("PSX Toolkit")
	if object is PSXSequence and is_instance_valid(_timeline):
		_timeline.edit(object)
		if is_instance_valid(_workspace): _workspace.tabs.current_tab = 4; EditorInterface.set_main_screen_editor("PSX Toolkit")

func _new_sequence() -> void:
	var sequence := PSXSequence.new()
	DESIGN.inspect_resource(sequence)
	_edit(sequence)

func _open_timeline_demo() -> void:
	var path := "res://examples/timeline/four_rooms.tres"
	if ResourceLoader.exists(path):
		var sequence := load(path) as PSXSequence
		DESIGN.inspect_resource(sequence)
		_edit(sequence)

func _create_room(is_3d: bool) -> void:
	var directory := "res://rooms"
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK:
		_status.text = "Cannot create rooms folder: " + error_string(error)
		return
	var stem := "gallery" if is_3d else "adventure"
	var path := directory + "/" + stem + ".tscn"
	var suffix := 2
	while FileAccess.file_exists(path):
		path = directory + "/" + stem + "_%d.tscn" % suffix
		suffix += 1
	var root: Node = BUILDER.build_3d() if is_3d else BUILDER.build_2d()
	error = BUILDER.save_room(root, path)
	if error != OK:
		_status.text = "Room save failed: " + error_string(error)
		return
	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(path)
	EditorInterface.set_main_screen_editor("3D" if is_3d else "2D")
	_status.text = "Created " + path + ". Press F6 to play this room."

func _apply_preset() -> void:
	var size := Vector2i(426, 240) if _preset.selected == 0 else Vector2i(320, 240)
	var next := {
		"display/window/size/viewport_width": size.x,
		"display/window/size/viewport_height": size.y,
		"display/window/size/window_width_override": size.x * 3,
		"display/window/size/window_height_override": size.y * 3,
		"display/window/stretch/mode": "viewport",
		"display/window/stretch/scale_mode": "integer",
		"rendering/textures/canvas_textures/default_texture_filter": 0,
	}
	var previous := {}
	for key in next:
		previous[key] = ProjectSettings.get_setting(key) if ProjectSettings.has_setting(key) else null
	var history := get_undo_redo()
	history.create_action("Apply PSX display preset")
	history.add_do_method(self, "_write_settings", next)
	history.add_undo_method(self, "_write_settings", previous)
	history.commit_action()

func _write_settings(values: Dictionary) -> void:
	for key in values:
		ProjectSettings.set_setting(key, values[key])
	var result := ProjectSettings.save()
	_status.text = "Display settings saved. Restart the running game to see changes." if result == OK else "Settings save failed: " + error_string(result)

func _button(title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(callback)
	_dock.add_child(button)

func _label(text: String) -> void:
	var label := Label.new()
	label.text = text
	_dock.add_child(label)

func _create_primer() -> void:
	var folder := "res://primers/adventure"
	var suffix := 2
	while DirAccess.dir_exists_absolute(folder):
		folder = "res://primers/adventure_%d" % suffix
		suffix += 1
	var result := ADVENTURE.generate(folder)
	if result.error != OK:
		_status.text = "Primer creation failed: " + error_string(result.error)
		return
	_primer_folder = folder
	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(result.entry)
	EditorInterface.set_main_screen_editor("2D")
	_status.text = "Created " + folder + ". F6 plays the primer. controls.tres defines all bindings."

func _edit_primer_controls() -> void:
	# Prefer the active room's assigned profile over the last generated project.
	var room := EditorInterface.get_edited_scene_root()
	if room != null:
		for node in room.find_children("*", "Node", true, false):
			if (node is PSXAdventureInput or node is PSXSideInput) and node.profile != null:
				DESIGN.inspect_resource(node.profile)
				return
	var path := _primer_folder + "/controls.tres"
	if ResourceLoader.exists(path):
		DESIGN.inspect_resource(load(path))
		_status.text = "Expand Use equipped consumable / Use selected ability. Change Button to swap B and Y."
	else: _status.text = "Create an adventure primer first."

func _open_inventory_designer() -> void:
	var room := EditorInterface.get_edited_scene_root()
	if room != null:
		var inventory := room.get_node_or_null("Player/Inventory")
		if inventory != null and inventory.get("layout") is PSXInventoryLayout:
			_edit(inventory.layout)
			return
	var path := _primer_folder + "/inventory_layout.tres"
	var layout := load(path) as PSXInventoryLayout if ResourceLoader.exists(path) else PSXInventoryLayout.create()
	_edit(layout)

func _create_side_primer(kind: int) -> void:
	var stem: String = ["platformer", "run_and_gun", "metroidvania"][kind]
	var folder := "res://primers/" + stem
	var suffix := 2
	while DirAccess.dir_exists_absolute(folder):
		folder = "res://primers/%s_%d" % [stem, suffix]
		suffix += 1
	var result := SIDE.generate(folder, kind)
	if result.error != OK:
		_status.text = "Primer creation failed: " + error_string(result.error)
		return
	_primer_folder = folder
	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(result.entry)
	EditorInterface.set_main_screen_editor("2D")
	_status.text = "Created " + folder + ". F6 plays it. world.tres defines routes; preset.tres enables attacks and UI."
func _edit_world() -> void:
	var room := EditorInterface.get_edited_scene_root()
	if room != null and room.get("world") is PSXStageWorld:
		DESIGN.inspect_resource(room.world)
		_status.text = "Edit Nodes / Routes for progression. Expand Rail Preset (3D) or Preset (2D) for movement, attacks and UI."
	elif ResourceLoader.exists(_primer_folder + "/world.tres"):
		DESIGN.inspect_resource(load(_primer_folder + "/world.tres"))
	else: _status.text = "Open or create a Platformer, Run and Gun or Metroidvania primer first."

func _create_rail_primer() -> void:
	var folder := "res://primers/platformer_3d"
	var suffix := 2
	while DirAccess.dir_exists_absolute(folder):
		folder = "res://primers/platformer_3d_%d" % suffix
		suffix += 1
	var result := RAIL.generate(folder)
	if result.error != OK:
		_status.text = "Primer creation failed: " + error_string(result.error)
		return
	_primer_folder = folder
	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(result.entry)
	EditorInterface.set_main_screen_editor("3D")
	_status.text = "Created " + folder + ". F6 explores the map. Open windway.tscn to edit its movement and camera paths."

func _edit_rail(node_name: String) -> void:
	var room := EditorInterface.get_edited_scene_root()
	var path := room.get_node_or_null(node_name) as Path3D if room != null else null
	if path == null:
		_status.text = "Open a 3D stage such as windway.tscn first. The world map uses free movement."
		return
	EditorInterface.set_main_screen_editor("3D")
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(path)
	DESIGN.inspect_node(path)
	_status.text = "Drag the native Path3D points/handles. Keep movement points level; place platforms separately along the route."

func _create_rpg_primer(use_3d: bool) -> void:
	var stem := "rpg_3d" if use_3d else "rpg_2d"
	var folder := "res://primers/" + stem
	var suffix := 2
	while DirAccess.dir_exists_absolute(folder):
		folder = "res://primers/%s_%d" % [stem, suffix]
		suffix += 1
	var result := RPG.generate(folder, use_3d)
	if result.error != OK:
		_status.text = "RPG creation failed: " + error_string(result.error)
		return
	_primer_folder = folder
	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(result.entry)
	EditorInterface.set_main_screen_editor("3D" if use_3d else "2D")
	_status.text = "Created " + folder + ". F6 explores the field. Encounter resources select formation; the RPG profile holds party and rules."
func _edit_rpg() -> void:
	var room := EditorInterface.get_edited_scene_root()
	if room != null and room.get("rpg_profile") is PSXRPGProfile:
		DESIGN.inspect_resource(room.rpg_profile)
		_status.text = "Edit Party, Rules, Layout, Items and Transition. Each encounter can override its layout and enemy AI."
	elif ResourceLoader.exists(_primer_folder + "/rpg_profile.tres"): DESIGN.inspect_resource(load(_primer_folder + "/rpg_profile.tres"))
	else: _status.text = "Open or create an RPG primer first."
func _edit_rpg_camera() -> void:
	var room := EditorInterface.get_edited_scene_root()
	var path := room.get_node_or_null("CameraPath") if room != null else null
	if not path is Path3D:
		_status.text = "Open a 3D RPG field scene first."
		return
	EditorInterface.set_main_screen_editor("3D")
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(path)
	DESIGN.inspect_node(path)
	_status.text = "Drag CameraPath points to frame the room. CameraGuide maps free player movement to camera progress."

func _create_horror_primer() -> void:
	var folder := "res://primers/survival_horror"
	var suffix := 2
	while DirAccess.dir_exists_absolute(folder):
		folder = "res://primers/survival_horror_%d" % suffix; suffix += 1
	var result := HORROR.generate(folder)
	if result.error != OK: _status.text = "Horror creation failed: " + error_string(result.error); return
	_primer_folder = folder
	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(result.entry)
	EditorInterface.set_main_screen_editor("3D")
	_status.text = "Created " + folder + ". F6 plays. L2 aims, R2 fires, Y switches combat views."
func _edit_horror() -> void:
	var room := EditorInterface.get_edited_scene_root()
	if room != null and room.get("horror_profile") is PSXHorrorProfile: DESIGN.inspect_resource(room.horror_profile)
	else: _status.text = "Open a survival horror room first."
func _edit_horror_cameras() -> void:
	var room := EditorInterface.get_edited_scene_root()
	var zone := room.get_node_or_null("CameraZone1") if room != null else null
	if zone == null: _status.text = "Open a survival horror room first."; return
	EditorInterface.set_main_screen_editor("3D")
	EditorInterface.get_selection().clear(); EditorInterface.get_selection().add_node(zone); DESIGN.inspect_node(zone)
	_status.text = "Edit the zone Extent / Priority and move its FixedCamera child. Cameras lists the room's zones."
func _create_action_3d_primer() -> void:
	var folder := "res://primers/action_3d"
	var suffix := 2
	while DirAccess.dir_exists_absolute(folder): folder = "res://primers/action_3d_%d" % suffix; suffix += 1
	var result := ACTION_3D.generate(folder)
	if result.error != OK: _status.text = "3D action creation failed: " + error_string(result.error); return
	_primer_folder = folder; EditorInterface.get_resource_filesystem().scan(); EditorInterface.open_scene_from_path(result.entry); EditorInterface.set_main_screen_editor("3D")
	_status.text = "Created " + folder + ". Left stick moves, right stick aims, R2 fires, A jumps. Edit action_profile.tres to customize."

func _has_main_screen() -> bool: return true
func _get_plugin_name() -> String: return "PSX Toolkit"
func _get_plugin_icon() -> Texture2D: return EditorInterface.get_editor_theme().get_icon("Game", "EditorIcons")
func _make_visible(value: bool) -> void:
	if is_instance_valid(_workspace): _workspace.visible = value
func _build_workspace() -> void:
	_workspace = preload("res://addons/psx_toolkit/editor/workspace_shell.gd").new()
	_workspace.host = self
	EditorInterface.get_editor_main_screen().add_child(_workspace)
	_workspace.hide(); _timeline = _workspace.timeline; _inventory_editor = _workspace.inventory; _status = _workspace.status
	_wizard = preload("res://addons/psx_toolkit/editor/setup_wizard_visual.gd").new(); add_child(_wizard); _wizard.setup_requested.connect(_setup_game)
	scene_changed.connect(_scene_context)
	var path := str(ProjectSettings.get_setting("psx_toolkit/game", ""))
	if not path.is_empty() and ResourceLoader.exists(path) and load(path) is PSXGameDefinition: _activate_game(load(path), false)
	elif DisplayServer.get_name() != "headless": _show_setup.call_deferred()
func _show_setup() -> void:
	EditorInterface.set_main_screen_editor("PSX Toolkit")
	if not _wizard.visible:
		var available := Vector2(EditorInterface.get_base_control().get_window().size) * 0.85
		var requested := Vector2i(minf(1060, available.x), minf(680, available.y))
		_wizard.popup_centered_clamped(requested, 0.85)
func _setup_game(title: String, genre: String, folder: String, options: Dictionary) -> void:
	_wizard.get_ok_button().disabled = true
	var result: Dictionary = preload("res://addons/psx_toolkit/editor/game_builder.gd").create_game(title, genre, folder, options)
	_wizard.get_ok_button().disabled = false
	if result.error != OK: _wizard.status.text = result.get("message", "Could not create the game: " + error_string(result.error)); return
	_activate_game(result.game)
	var settings := {"application/run/main_scene": result.entry, "display/window/size/viewport_width": 426, "display/window/size/viewport_height": 240, "display/window/size/window_width_override": 1278, "display/window/size/window_height_override": 720, "display/window/stretch/mode": "viewport", "display/window/stretch/scale_mode": "integer", "rendering/textures/canvas_textures/default_texture_filter": 0}
	for key in settings: ProjectSettings.set_setting(key, settings[key])
	ProjectSettings.save(); EditorInterface.get_resource_filesystem().scan(); _wizard.hide(); _open_game_room(result.entry)
	_select_player_manager()
	_status.text = "Created " + title + ". PlayerManager configures the player. F5 runs your new game."
func _activate_game(value: PSXGameDefinition, persist := true) -> void:
	_game = value; _primer_folder = value.content_folder
	_workspace.edit_game(value)
	if persist and not value.resource_path.is_empty(): ProjectSettings.set_setting("psx_toolkit/game", value.resource_path); ProjectSettings.save()
func _scene_context(scene: Node) -> void:
	if scene != null and scene.has_meta("psx_game"):
		var path: String = scene.get_meta("psx_game")
		if ResourceLoader.exists(path) and load(path) is PSXGameDefinition and (_game == null or _game.resource_path != path): _activate_game(load(path), false)
func _open_game_room(path: String) -> void:
	EditorInterface.open_scene_from_path(path)
	EditorInterface.set_main_screen_editor("3D" if _game != null and _game.is_3d() else "2D")
func _select_player_manager() -> void:
	var room := EditorInterface.get_edited_scene_root()
	if room == null or room.get_node_or_null("PlayerManager") == null:
		if _game != null: _open_game_room(_game.entry_scene); room = EditorInterface.get_edited_scene_root()
	var manager := room.get_node_or_null("PlayerManager") if room != null else null
	if manager == null: _status.text = "Open a room generated by the game setup wizard."; return
	EditorInterface.get_selection().clear(); EditorInterface.get_selection().add_node(manager); DESIGN.inspect_node(manager)
func _add_game_room() -> void:
	if _game == null: return
	_save_external_data()
	var result: Dictionary = preload("res://addons/psx_toolkit/editor/game_builder.gd").add_room(_game)
	if result.error != OK: _status.text = error_string(result.error); return
	EditorInterface.get_resource_filesystem().scan(); _open_game_room(result.path)
	_status.text = "Created " + result.path + ". Connect its doors and update world routes as needed."
func _save_external_data() -> void:
	PSXPlayerManager.save_edited()
	if is_instance_valid(_workspace) and _workspace.has_method("save_page_resources"): _workspace.save_page_resources()
	if is_instance_valid(_workspace) and is_instance_valid(_workspace.rhythm_editor) and _workspace.rhythm_editor.chart != null: _workspace.rhythm_editor.save_chart()
	if _game != null and _game.player_settings != null and not _game.player_settings.resource_path.is_empty(): ResourceSaver.save(_game.player_settings, _game.player_settings.resource_path)
	if is_instance_valid(_workspace) and _workspace.map_editor.world != null: _workspace.map_editor.save_map()
	if is_instance_valid(_inventory_editor) and _inventory_editor.layout != null and not _inventory_editor.layout.resource_path.is_empty(): ResourceSaver.save(_inventory_editor.layout, _inventory_editor.layout.resource_path)
	if is_instance_valid(_timeline) and _timeline.sequence != null and not _timeline.sequence.resource_path.is_empty(): ResourceSaver.save(_timeline.sequence, _timeline.sequence.resource_path)
func _place_item(item: PSXItem) -> void:
	var room := EditorInterface.get_edited_scene_root()
	if room == null or room.get_node_or_null("Player") == null: _status.text = "Open a game room before placing a pickup."; return
	var actor := room.get_node("Player")
	var pickup: Node = Area3D.new() if actor is Node3D else Area2D.new()
	pickup.set_script(preload("res://addons/psx_toolkit/runtime/item_pickup.gd")); pickup.name = str(item.id).to_pascal_case() + "Pickup"; pickup.item = item; pickup.state_key = StringName("pickup:" + str(Time.get_ticks_usec())); pickup.collision_layer = 0; pickup.collision_mask = 2
	if actor is Node3D:
		pickup.position = actor.position + Vector3(2, 0.7, 0)
		var shape := CollisionShape3D.new(); var sphere := SphereShape3D.new(); sphere.radius = 0.8; shape.shape = sphere; pickup.add_child(shape)
		if item.icon != null:
			var sprite := Sprite3D.new(); sprite.texture = item.icon; sprite.pixel_size = 0.025; sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED; pickup.add_child(sprite)
		else: preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd").box(pickup, "Item", Vector3.ZERO, Vector3.ONE * 0.5, Color("e9ca80"))
	else:
		pickup.position = actor.position + Vector2(48, -12)
		var shape := CollisionShape2D.new(); var circle := CircleShape2D.new(); circle.radius = 12; shape.shape = circle; pickup.add_child(shape)
		var sprite := Sprite2D.new(); sprite.texture = item.icon if item.icon != null else load("res://addons/psx_toolkit/primers/action_adventure/art/key.svg"); pickup.add_child(sprite)
	var history := get_undo_redo(); history.create_action("Place inventory item pickup", UndoRedo.MERGE_DISABLE, room); history.add_do_method(self, "_insert_pickup", room, pickup); history.add_undo_method(room, "remove_child", pickup); history.add_do_reference(pickup); history.commit_action()
	EditorInterface.get_selection().clear(); EditorInterface.get_selection().add_node(pickup); DESIGN.inspect_node(pickup)
	EditorInterface.set_main_screen_editor("3D" if actor is Node3D else "2D")
func _insert_pickup(room: Node, pickup: Node) -> void:
	room.add_child(pickup, true); pickup.owner = room; ADVENTURE._own(pickup, room)
