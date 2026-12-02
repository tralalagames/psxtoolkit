@tool
extends Node
const EDITOR = preload("res://addons/psx_toolkit/editor/timeline_visual.gd")
var failures := 0
var host: EditorPlugin

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	# Let the editor finish its asynchronous filesystem/class initialization.
	for frame in 120:
		await get_tree().process_frame
	var panel := EDITOR.new()
	panel.undo = host.get_undo_redo()
	add_child(panel)
	var sequence := load("res://examples/timeline/four_rooms.tres").duplicate(true) as PSXSequence
	panel.edit(sequence)
	_check(panel._board.segment == sequence.segments[0], "Editor opens first room segment")
	panel._select_clip(0)
	panel._timing(0, 0.4, 2.1)
	_check(is_equal_approx(sequence.segments[0].clips[0].start, 0.4), "Timeline retime updates the resource")
	var history: UndoRedo = panel.undo.get_history_undo_redo(panel.undo.get_object_history_id(sequence))
	history.undo()
	_check(is_equal_approx(sequence.segments[0].clips[0].start, 0), "Undo restores clip timing")
	history.redo()
	_check(is_equal_approx(sequence.segments[0].clips[0].duration, 2.1), "Redo restores resized duration")
	panel._duplicate_clip()
	_check(sequence.segments[0].clips.size() == 8 and sequence.segments[0].clips[7] != sequence.segments[0].clips[0], "Duplicate creates an independent clip")
	panel._remove_clip()
	_check(sequence.segments[0].clips.size() == 7, "Remove clip updates its room")
	panel._choose_segment(2)
	_check(panel._preview.bindings[&"hero"] is Node3D, "Room picker loads 3D preview")
	panel._seek(2)
	_check(is_equal_approx(panel.playhead, 2), "Timeline seek updates playhead")
	panel._move_segment(-1)
	_check(sequence.segments[1].title == "Gallery / 3D", "Rooms can be reordered")
	history.undo()
	_check(sequence.segments[1].title == "Observatory / 2D", "Room order supports undo")
	_check(panel._preview.segment == panel._segment(), "Undo keeps preview bound to the selected room")
	panel._confirmed_remove()
	history.undo()
	_check(sequence.segments.size() == 4, "Removing a room is undoable")
	panel._choose_segment(0)
	panel._select_clip(0)
	panel._open_room()
	for frame in 3: await get_tree().process_frame
	var room := EditorInterface.get_edited_scene_root()
	var hero := room.get_node("Player") as Node2D
	hero.position = Vector2(140, 125)
	panel._capture(true)
	_check(sequence.segments[0].clips[0].to_2d.origin == Vector2(140, 125), "Capture end records a visually positioned 2D actor")
	_check(hero.position == Vector2(140, 125), "Capture does not reposition the authored node")
	panel._place(false)
	_check(hero.position == sequence.segments[0].clips[0].from_2d.origin, "Place at start restores the authored start pose")
	panel._choose_segment(2)
	panel._select_clip(2)
	panel._open_room()
	for frame in 3: await get_tree().process_frame
	room = EditorInterface.get_edited_scene_root()
	var camera := room.get_node("WideCamera") as Camera3D
	camera.position = Vector3(8, 6, 10)
	camera.fov = 52
	panel._capture(true)
	_check(sequence.segments[2].clips[2].to_3d.origin == Vector3(8, 6, 10) and sequence.segments[2].clips[2].to_fov == 52, "Capture end records 3D camera transform and FOV")
	panel._select_target()
	_check(EditorInterface.get_selection().get_selected_nodes().has(camera), "Select target focuses the correct scene node")
	panel._save_at("res://editor_saved_sequence.tres")
	var saved := ResourceLoader.load("res://editor_saved_sequence.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as PSXSequence
	_check(saved.segments[2].clips[2].to_fov == 52, "Editor Save preserves captured poses")
	panel._choose_segment(0)
	panel._assign_room(sequence.segments[2].room_path)
	_check(panel._preview.bindings[&"hero"] is Node3D and sequence.segments[0].gameplay_camera_id == &"wide_camera", "Assigning a room refreshes preview and camera defaults")
	var room_history: UndoRedo = panel.undo.get_history_undo_redo(panel.undo.get_object_history_id(sequence))
	room_history.undo()
	_check(panel._preview.bindings[&"hero"] is Node2D and sequence.segments[0].gameplay_camera_id == &"room_camera", "Undo room assignment restores preview and camera defaults")
	room_history.redo()
	_check(panel._preview.bindings[&"hero"] is Node3D and sequence.segments[0].gameplay_camera_id == &"wide_camera", "Redo room assignment preserves defaults")
	panel._choose_segment(3)
	panel._set_transition(PSXTransition.Style.SHATTER, 1.7)
	_check(sequence.segments[3].transition.style == PSXTransition.Style.SHATTER and is_equal_approx(sequence.segments[3].transition.duration, 1.7), "Editor configures transition style and duration")
	room_history.undo()
	_check(sequence.segments[3].transition.style == PSXTransition.Style.DISSOLVE, "Transition settings support undo")
	room_history.redo()
	panel._kind.select(PSXClip.Kind.GIVE_ITEM)
	panel._add_clip()
	var item_clip: PSXClip = panel._clip()
	_check(item_clip.kind == PSXClip.Kind.GIVE_ITEM and panel._board.lane(item_clip) == "Items", "Give-item clip has a dedicated draggable lane")
	panel._change(item_clip, {"item": load("res://examples/timeline/astral_key.tres"), "quantity": 3, "grant_key": &"editor_award"}, "Configure item", true)
	_check(panel._details.get_child(1) is EditorResourcePicker and item_clip.item.id == &"astral_key", "Item picker edits the item definition without scripting")
	panel._preview.seek(item_clip.start)
	_check(panel._preview._events.text.contains("not fired"), "Item preview is a non-executing marker")
	panel._save_at("res://editor_saved_sequence.tres")
	saved = ResourceLoader.load("res://editor_saved_sequence.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as PSXSequence
	var saved_item: PSXClip = saved.segments[3].clips.back()
	_check(saved_item.quantity == 3 and saved_item.grant_key == &"editor_award" and saved.segments[3].transition.style == PSXTransition.Style.SHATTER, "Item and transition settings survive editor save")
	var primer_plugin := preload("res://addons/psx_toolkit/editor/plugin.gd").new()
	primer_plugin._status = Label.new()
	primer_plugin._create_primer()
	for frame in 4: await get_tree().process_frame
	var primer_path: String = primer_plugin._primer_folder
	_check(ResourceLoader.exists(primer_path + "/courtyard.tscn") and ResourceLoader.exists(primer_path + "/controls.tres"), "Editor creates the action-adventure primer with controls resource")
	_check(EditorInterface.get_edited_scene_root().scene_file_path == primer_path + "/courtyard.tscn", "Primer creation opens its playable starting room")
	primer_plugin._edit_primer_controls()
	for frame in 2: await get_tree().process_frame
	var inspected := EditorInterface.get_inspector().get_edited_object()
	_check(inspected is PSXAdventureControls and inspected.resource_path == primer_path + "/controls.tres", "Edit primer controls opens the assigned profile in Inspector")
	primer_plugin._create_primer()
	for frame in 4: await get_tree().process_frame
	_check(primer_plugin._primer_folder != primer_path and ResourceLoader.exists(primer_path + "/courtyard.tscn"), "Creating another primer preserves the earlier folder")
	var inventory_editor := preload("res://addons/psx_toolkit/editor/inventory_editor.gd").new()
	inventory_editor.undo = host.get_undo_redo()
	add_child(inventory_editor)
	var layout := PSXInventoryLayout.create()
	inventory_editor.edit(layout)
	_check(layout.canvas_size == Vector2i(426, 240) and layout.validate().is_empty(), "Inventory designer starts with a valid widescreen canvas")
	var original := layout.sections[0].position
	inventory_editor._move(0, original + Vector2i(2, 2))
	var inventory_history: UndoRedo = inventory_editor.undo.get_history_undo_redo(inventory_editor.undo.get_object_history_id(layout))
	_check(layout.sections[0].position == original + Vector2i(2, 2), "Designer section positions update the layout resource")
	inventory_history.undo()
	_check(layout.sections[0].position == original, "Inventory move supports undo")
	inventory_history.redo()
	_check(layout.sections[0].position == original + Vector2i(2, 2), "Inventory move supports redo")
	inventory_editor._select(1)
	inventory_editor._change(layout.sections[1], {"slot_count": 8, "columns": 4, "cell_size": 20, "gap": 2}, "Resize slots")
	_check(inventory_editor.canvas.view.panels[1].size == Vector2(layout.sections[1].extent()), "Runtime preview uses edited slot count, size, columns and spacing")
	var canvas = inventory_editor.canvas
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = (Vector2(layout.sections[0].position) + Vector2(5, 5)) * canvas.zoom
	canvas._gui_input(press)
	var motion := InputEventMouseMotion.new()
	motion.position = press.position + Vector2(6, 6) * canvas.zoom
	canvas._gui_input(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = motion.position
	canvas._gui_input(release)
	_check(layout.sections[0].position == original + Vector2i(8, 8), "Dragging the preview writes a snapped pixel position")
	inventory_history.undo()
	_check(layout.sections[0].position == original + Vector2i(2, 2), "A drag is one undoable transaction")
	inventory_editor._duplicate()
	_check(layout.sections.size() == 7 and layout.sections[0] != layout.sections[6], "Inventory section duplication creates an independent resource")
	inventory_editor._remove()
	_check(layout.sections.size() == 6, "Inventory sections can be removed")
	inventory_editor._save_at("res://inventory_saved.tres")
	var reloaded := ResourceLoader.load("res://inventory_saved.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as PSXInventoryLayout
	_check(reloaded.sections[1].slot_count == 8 and reloaded.sections[1].cell_size == 20, "Inventory layout saves and reloads its grid configuration")
	var inventory_node := EditorInterface.get_edited_scene_root().get_node("Player/Inventory")
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(inventory_node)
	inventory_editor._assign()
	_check(inventory_node.layout == layout, "Designer assigns its layout to the selected Inventory component")
	var scene_history: UndoRedo = inventory_editor.undo.get_history_undo_redo(inventory_editor.undo.get_object_history_id(inventory_node))
	scene_history.undo()
	_check(inventory_node.layout != layout, "Assigning a layout supports scene undo")
	scene_history.clear_history()
	inventory_history.clear_history()
	inventory_editor.free()
	for kind in 3:
		primer_plugin._create_side_primer(kind)
		for frame in 6: await get_tree().process_frame
		var side_folder: String = primer_plugin._primer_folder
		var side_world := load(side_folder + "/world.tres") as PSXStageWorld
		_check(side_world != null and side_world.validate().is_empty(), "Editor generates valid side-scroller primer %d" % kind)
		_check(EditorInterface.get_edited_scene_root().scene_file_path == (side_world.node(side_world.start).scene_path if kind == 2 else side_world.map_scene), "Editor opens correct map/room entry for primer %d" % kind)
		primer_plugin._edit_primer_controls()
		for frame in 2: await get_tree().process_frame
		_check(EditorInterface.get_inspector().get_edited_object() is PSXSideControls, "Side-scroller controls remain directly editable")
		primer_plugin._edit_world()
		for frame in 2: await get_tree().process_frame
		_check(EditorInterface.get_inspector().get_edited_object() == side_world, "World/preset action opens the active world's resource")
	primer_plugin._create_rail_primer()
	for frame in 6: await get_tree().process_frame
	var rail_folder: String = primer_plugin._primer_folder
	var rail_world := load(rail_folder + "/world.tres") as PSXStageWorld
	_check(rail_world != null and rail_world.validate().is_empty(), "Editor creates valid 3D platformer with native scene resources")
	_check(EditorInterface.get_edited_scene_root().scene_file_path == rail_world.map_scene, "3D primer opens its free movement map")
	primer_plugin._edit_primer_controls()
	for frame in 2: await get_tree().process_frame
	_check(EditorInterface.get_inspector().get_edited_object() is PSXSideControls, "3D controls use the editable binding profile")
	EditorInterface.open_scene_from_path(rail_folder + "/windway.tscn")
	for frame in 4: await get_tree().process_frame
	primer_plugin._edit_rail("MovementRail")
	_check(EditorInterface.get_selection().get_selected_nodes()[0] is PSXGameplayRail3D, "Movement-path shortcut selects the native Path3D gizmo")
	primer_plugin._edit_rail("CameraRail")
	_check(EditorInterface.get_selection().get_selected_nodes()[0].name == "CameraRail", "Camera-path shortcut selects its independent Path3D")
	for frame in 2: await get_tree().process_frame
	primer_plugin._edit_world()
	for frame in 2: await get_tree().process_frame
	_check(EditorInterface.get_inspector().get_edited_object() == rail_world and rail_world.rail_preset != null, "3D world exposes its movement and camera preset")
	for use_3d in [false, true]:
		primer_plugin._create_rpg_primer(use_3d)
		for frame in 6: await get_tree().process_frame
		var rpg_folder: String = primer_plugin._primer_folder
		var rpg_profile := load(rpg_folder + "/rpg_profile.tres") as PSXRPGProfile
		_check(rpg_profile != null and rpg_profile.validate().is_empty(), "Editor generates a valid RPG profile and party")
		_check(EditorInterface.get_edited_scene_root().scene_file_path == rpg_profile.entry_scene, "RPG creation opens the field scene")
		primer_plugin._edit_rpg()
		for frame in 2: await get_tree().process_frame
		_check(EditorInterface.get_inspector().get_edited_object() == rpg_profile, "RPG authoring shortcut opens party, rules and presentation settings")
		primer_plugin._edit_primer_controls()
		for frame in 2: await get_tree().process_frame
		_check(EditorInterface.get_inspector().get_edited_object() == rpg_profile.controls, "RPG controls use the editable bindings profile")
		for index in (4 if use_3d else 3):
			var battle_layout := load(rpg_folder + "/layout_%d.tres" % index) as PSXRPGBattleLayout
			_check(battle_layout.use_3d == use_3d and battle_layout.formation == (index if index < 3 else 0), "Generator preserves battle formation %d" % index)
		if use_3d:
			primer_plugin._edit_rpg_camera()
			_check(EditorInterface.get_selection().get_selected_nodes()[0].name == "CameraPath", "RPG camera shortcut selects the scene's independent spline")
	for mode in ["horror", "action"]:
		if mode == "horror": primer_plugin._create_horror_primer()
		else: primer_plugin._create_action_3d_primer()
		for frame in 6: await get_tree().process_frame
		var action_folder: String = primer_plugin._primer_folder
		var path := action_folder + ("/horror_profile.tres" if mode == "horror" else "/action_profile.tres")
		var action_profile := load(path) as PSXHorrorProfile
		_check(action_profile != null and action_profile.controls != null, "Editor generates configurable " + mode + " profile")
		_check(EditorInterface.get_edited_scene_root().scene_file_path == action_profile.entry_scene, mode + " creation opens its playable room")
		primer_plugin._edit_horror()
		for frame in 2: await get_tree().process_frame
		_check(EditorInterface.get_inspector().get_edited_object() == action_profile, mode + " shortcut opens movement, camera and inventory settings")
		primer_plugin._edit_primer_controls()
		for frame in 2: await get_tree().process_frame
		_check(EditorInterface.get_inspector().get_edited_object() == action_profile.controls, mode + " controls shortcut uses the active room")
		var probe: Node = load(action_folder + "/player.tscn").instantiate()
		_check(probe.inventory.layout == action_profile.inventory_layout and probe.combat != null, mode + " generated player connects its editable components")
		probe.free()
		if mode == "horror":
			primer_plugin._edit_horror_cameras()
			_check(EditorInterface.get_selection().get_selected_nodes()[0] is PSXHorrorCameraZone, "Fixed-camera shortcut selects its editable zone")
		else: _check(action_profile is PSXAction3DProfile, "Third-person starter exposes independent movement and aim configuration")
	primer_plugin._status.free()
	primer_plugin.free()
	room_history.clear_history()
	history.clear_history()
	panel.free()
	for frame in 3:
		await get_tree().process_frame
	print("Timeline editor checks: ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)

func _check(value: bool, description: String) -> void:
	if value:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)
