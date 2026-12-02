@tool
extends VBoxContainer
const DESIGN = preload("res://addons/psx_toolkit/editor/ui.gd")
const BOARD = preload("res://addons/psx_toolkit/editor/timeline_board.gd")
const PREVIEW = preload("res://addons/psx_toolkit/editor/timeline_preview.gd")
const MODEL = preload("res://addons/psx_toolkit/runtime/timeline_model.gd")
const LEGACY = preload("res://addons/psx_toolkit/editor/sequence_editor.gd")
var undo: EditorUndoRedoManager
var sequence: PSXSequence
var segment_index: int = -1
var selected: int = -1
var playhead: float = 0.0
var _playing: bool = false
var _updating: bool = false
var _modern: VBoxContainer
var _legacy: VBoxContainer
var _rooms: OptionButton
var _board: Control
var _preview: VBoxContainer
var _kind: OptionButton
var _details: VBoxContainer
var _status: Label
var _title: LineEdit
var _save_dialog: EditorFileDialog
var _open_dialog: EditorFileDialog
var _room_dialog: EditorFileDialog
var _play_button: Button
var _transition_style: OptionButton
var _transition_seconds: SpinBox
var _room_info: Label

func _ready() -> void:
	custom_minimum_size.y = 420
	_modern = VBoxContainer.new()
	add_child(_modern)
	var top := HBoxContainer.new()
	_modern.add_child(top)
	_title = LineEdit.new()
	_title.placeholder_text = "Cutscene title"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.focus_exited.connect(func():
		if sequence != null and _title.text != sequence.title:
			_change(sequence, {"title": _title.text}, "Rename cutscene")
	)
	top.add_child(_title)
	_button(top, "Open…", func(): _open_dialog.popup_centered_ratio(0.65))
	_button(top, "Save", _save)
	_button(top, "Validate", _validate)
	_play_button = _button(top, "Play preview", _toggle_play)
	_button(top, "Rewind", func(): _playing = false; _seek(0))
	var room_bar := HBoxContainer.new()
	_modern.add_child(room_bar)
	_rooms = OptionButton.new()
	_rooms.custom_minimum_size.x = 220
	_rooms.item_selected.connect(_choose_segment)
	room_bar.add_child(_rooms)
	_button(room_bar, "+ Room", _add_segment)
	_button(room_bar, "Earlier", func(): _move_segment(-1))
	_button(room_bar, "Later", func(): _move_segment(1))
	_button(room_bar, "Remove room", _remove_segment)
	_button(room_bar, "Choose scene…", func():
		if _segment() != null: _room_dialog.popup_centered_ratio(0.65)
	)
	_button(room_bar, "Open room", _open_room)
	_button(room_bar, "Room settings", func():
		if _segment() != null: DESIGN.inspect_resource(_segment())
	)
	var transition_bar := HBoxContainer.new()
	_modern.add_child(transition_bar)
	_label(transition_bar, "Enter room with")
	_transition_style = OptionButton.new()
	for style in ["Fade to black", "Dissolve", "Crack and fall"]: _transition_style.add_item(style)
	transition_bar.add_child(_transition_style)
	_transition_style.item_selected.connect(func(index): _set_transition(index, _transition_seconds.value))
	_label(transition_bar, "Seconds")
	_transition_seconds = SpinBox.new()
	_transition_seconds.min_value = 0.05
	_transition_seconds.max_value = 10
	_transition_seconds.step = 0.05
	transition_bar.add_child(_transition_seconds)
	_transition_seconds.value_changed.connect(func(value): _set_transition(_transition_style.selected, value))
	_label(transition_bar, "Final gameplay handoff: Room settings > Exit transition")
	_room_info = Label.new()
	_room_info.add_theme_font_size_override("font_size", 12)
	_modern.add_child(_room_info)
	var clip_bar := HBoxContainer.new()
	_modern.add_child(clip_bar)
	_kind = OptionButton.new()
	for name in ["Camera motion", "Character motion", "Dialogue", "Event", "Flag", "Give item"]:
		_kind.add_item(name)
	clip_bar.add_child(_kind)
	_button(clip_bar, "+ Clip at playhead", _add_clip)
	_button(clip_bar, "Duplicate", _duplicate_clip)
	_button(clip_bar, "Remove clip", _remove_clip)
	_button(clip_bar, "Reload preview", _reload_preview)
	var zoom := HSlider.new()
	zoom.min_value = 30
	zoom.max_value = 160
	zoom.value = 80
	zoom.custom_minimum_size.x = 100
	zoom.tooltip_text = "Timeline zoom"
	zoom.value_changed.connect(func(value): _board.pixels_per_second = value; _board.refresh())
	clip_bar.add_child(zoom)
	var body := HBoxContainer.new()
	_modern.add_child(body)
	_preview = PREVIEW.new()
	body.add_child(_preview)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(400, 215)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(scroll)
	_board = BOARD.new()
	_board.clip_selected.connect(_select_clip)
	_board.seek_requested.connect(_seek)
	_board.timing_changed.connect(_timing)
	scroll.add_child(_board)
	_details = VBoxContainer.new()
	right.add_child(_details)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.text = "Add a room, then add clips. Drag clips to retime; drag their right edge to resize."
	_modern.add_child(_status)
	_legacy = LEGACY.new()
	_legacy.undo = undo
	add_child(_legacy)
	_legacy.hide()
	_save_dialog = _dialog(EditorFileDialog.FILE_MODE_SAVE_FILE, "*.tres", _save_at)
	_open_dialog = _dialog(EditorFileDialog.FILE_MODE_OPEN_FILE, "*.tres", _open_sequence)
	_room_dialog = _dialog(EditorFileDialog.FILE_MODE_OPEN_FILE, "*.tscn", _assign_room)

func edit(value: PSXSequence) -> void:
	if sequence == value:
		return
	sequence = value
	_playing = false
	segment_index = 0 if not value.segments.is_empty() else -1
	selected = -1
	playhead = 0
	var legacy := value.segments.is_empty() and not value.steps.is_empty()
	_modern.visible = not legacy
	_legacy.visible = legacy
	if legacy:
		_legacy.edit(value)
	else:
		_refresh()
		_reload_preview()

func _segment() -> PSXSegment:
	if sequence == null or segment_index < 0 or segment_index >= sequence.segments.size():
		return null
	return sequence.segments[segment_index]

func _clip() -> PSXClip:
	var segment := _segment()
	if segment == null or selected < 0 or selected >= segment.clips.size():
		return null
	return segment.clips[selected]

func _refresh(details: bool = true) -> void:
	if _board == null:
		return
	_updating = true
	if sequence != null:
		segment_index = clampi(segment_index, 0, sequence.segments.size() - 1) if not sequence.segments.is_empty() else -1
	_title.text = sequence.title if sequence != null else ""
	_rooms.clear()
	if sequence != null:
		for index in sequence.segments.size():
			_rooms.add_item("%d / %s" % [index + 1, sequence.segments[index].title])
		if segment_index >= 0 and segment_index < _rooms.item_count:
			_rooms.select(segment_index)
	var segment := _segment()
	if _preview.segment != segment or (segment != null and _preview.loaded_path != segment.room_path):
		_preview.load_segment(segment)
	_room_info.text = segment.room_path + "   |   %.1fs + dialogue / item holds   |   Camera handoff occurs under cover" % segment.length() if segment != null else "No room selected. Add a room segment to begin."
	if segment != null:
		_transition_style.select(segment.transition.style if segment.transition != null else 0)
		_transition_seconds.value = segment.transition.duration if segment.transition != null else segment.fade_duration
	_board.segment = segment
	_board.selected = selected
	_board.refresh()
	if details:
		_show_details()
	_updating = false
	_preview.seek(playhead)

func _change(resource: Resource, values: Dictionary, description: String, rebuild: bool = false) -> void:
	if _updating or sequence == null:
		return
	undo.create_action(description, UndoRedo.MERGE_DISABLE, sequence)
	for key in values:
		undo.add_do_property(resource, key, values[key])
		undo.add_undo_property(resource, key, resource.get(key))
	undo.add_do_method(resource, "emit_changed")
	undo.add_undo_method(resource, "emit_changed")
	undo.add_do_method(self, "_refresh", rebuild)
	undo.add_undo_method(self, "_refresh", true)
	undo.commit_action()
	_playing = false
	_status.text = "Edited — save the sequence to keep changes."

func _choose_segment(index: int) -> void:
	_playing = false
	segment_index = index
	selected = -1
	playhead = 0
	_refresh()
	_reload_preview()

func _add_segment() -> void:
	if sequence == null:
		return
	var segment := PSXSegment.new()
	var root := EditorInterface.get_edited_scene_root()
	if root != null:
		segment.room_path = root.scene_file_path
		segment.title = root.name
		var defaults := _room_defaults(segment.room_path)
		segment.gameplay_camera_id = defaults.gameplay_camera_id
		segment.spawn_id = defaults.spawn_id
	var next: Array[PSXSegment] = sequence.segments.duplicate()
	next.append(segment)
	segment_index = next.size() - 1
	selected = -1
	_change(sequence, {"segments": next}, "Add timeline room", true)
	_reload_preview()

func _room_defaults(path: String) -> Dictionary:
	var result := {"gameplay_camera_id": &"", "spawn_id": &""}
	if not ResourceLoader.exists(path, "PackedScene"): return result
	var room := (load(path) as PackedScene).instantiate()
	var bindings := MODEL.targets(room)
	if bindings.get(&"entry") is Node2D or bindings.get(&"entry") is Node3D:
		result.spawn_id = &"entry"
	for id in bindings:
		var node: Node = bindings[id]
		if node is Camera2D or node is Camera3D:
			result.gameplay_camera_id = id
			break
	room.free()
	return result

func _move_segment(direction: int) -> void:
	if _segment() == null:
		return
	var destination := segment_index + direction
	if destination < 0 or destination >= sequence.segments.size():
		return
	var next: Array[PSXSegment] = sequence.segments.duplicate()
	var segment := next[segment_index]
	next.remove_at(segment_index)
	next.insert(destination, segment)
	segment_index = destination
	_change(sequence, {"segments": next}, "Reorder timeline rooms", true)
	_reload_preview()

func _remove_segment() -> void:
	if _segment() == null:
		return
	var next: Array[PSXSegment] = sequence.segments.duplicate()
	next.remove_at(segment_index)
	segment_index = mini(segment_index, next.size() - 1)
	selected = -1
	_change(sequence, {"segments": next}, "Remove timeline room", true)
	_reload_preview()

func _assign_room(path: String) -> void:
	if _segment() == null:
		return
	var values := _room_defaults(path)
	values["room_path"] = path
	values["title"] = path.get_file().get_basename().capitalize()
	_change(_segment(), values, "Assign timeline room", true)
	_reload_preview()

func _open_room() -> void:
	if _segment() != null and ResourceLoader.exists(_segment().room_path, "PackedScene"):
		EditorInterface.open_scene_from_path(_segment().room_path)
		_status.text = "Select a camera/character in the scene. Use the scene gizmos, then Capture start/end. Save the room after editing it."

func _add_clip() -> void:
	var segment := _segment()
	if segment == null:
		return
	var clip := PSXClip.new()
	clip.kind = _kind.selected as PSXClip.Kind
	clip.start = snappedf(playhead, 0.1)
	if clip.is_motion():
		for id in _preview.bindings:
			var node: Node = _preview.bindings[id]
			if _compatible(clip, node):
				clip.target_id = id
				for key in MODEL.capture(clip, node, false):
					clip.set(key, MODEL.capture(clip, node, false)[key])
				for key in MODEL.capture(clip, node, true):
					clip.set(key, MODEL.capture(clip, node, true)[key])
				break
	var next: Array[PSXClip] = segment.clips.duplicate()
	next.append(clip)
	selected = next.size() - 1
	_change(segment, {"clips": next}, "Add timeline clip", true)

func _compatible(clip: PSXClip, node: Node) -> bool:
	if node == null:
		return false
	if clip.kind == PSXClip.Kind.CAMERA:
		return node is Camera2D or node is Camera3D
	return (node is Node2D or node is Node3D) and not (node is Camera2D or node is Camera3D or node is Marker2D or node is Marker3D)

func _duplicate_clip() -> void:
	if _clip() == null:
		return
	var copy := _clip().duplicate(true) as PSXClip
	copy.start = _clip().end_time() + 0.1
	var next: Array[PSXClip] = _segment().clips.duplicate()
	next.append(copy)
	selected = next.size() - 1
	_change(_segment(), {"clips": next}, "Duplicate timeline clip", true)

func _remove_clip() -> void:
	if _clip() == null:
		return
	var next: Array[PSXClip] = _segment().clips.duplicate()
	next.remove_at(selected)
	selected = -1
	_change(_segment(), {"clips": next}, "Remove timeline clip", true)

func _select_clip(index: int) -> void:
	selected = index
	_show_details()

func _timing(index: int, start: float, duration: float) -> void:
	_change(_segment().clips[index], {"start": start, "duration": duration}, "Retime timeline clip", true)

func _show_details() -> void:
	for child in _details.get_children():
		_details.remove_child(child)
		child.queue_free()
	var clip := _clip()
	if clip == null:
		_label(_details, "Select a clip. Drag to move it; drag the right edge to change its length.")
		return
	var row := VBoxContainer.new()
	_details.add_child(row)
	var caption := LineEdit.new()
	caption.text = clip.label
	caption.placeholder_text = clip.caption()
	caption.custom_minimum_size.x = 150
	caption.focus_exited.connect(func():
		if caption.text != clip.label: _change(clip, {"label": caption.text}, "Rename timeline clip")
	)
	row.add_child(caption)
	_label(row, "Start")
	_spin(row, clip.start, func(v): _change(clip, {"start": v}, "Set clip start"), 0)
	if clip.kind not in [PSXClip.Kind.EVENT, PSXClip.Kind.FLAG, PSXClip.Kind.GIVE_ITEM]:
		_label(row, "Length")
		_spin(row, clip.duration, func(v): _change(clip, {"duration": v}, "Set clip length"), 0.1)
	_button(row, "Advanced", func(): DESIGN.inspect_resource(clip))
	if clip.is_motion():
		_motion_details(clip)
	elif clip.kind == PSXClip.Kind.DIALOGUE:
		var text := TextEdit.new()
		text.text = clip.text
		text.custom_minimum_size.y = 58
		text.focus_exited.connect(func():
			if text.text != clip.text: _change(clip, {"text": text.text}, "Edit dialogue")
		)
		_details.add_child(text)
		var hold := CheckBox.new()
		hold.text = "Hold all tracks at the end until the player continues"
		hold.button_pressed = clip.wait_for_input
		hold.toggled.connect(func(value): _change(clip, {"wait_for_input": value}, "Set dialogue hold"))
		_details.add_child(hold)
	elif clip.kind == PSXClip.Kind.GIVE_ITEM:
		var picker := EditorResourcePicker.new()
		picker.base_type = "PSXItem"
		picker.edited_resource = clip.item
		picker.resource_changed.connect(func(value): _change(clip, {"item": value}, "Choose item", true))
		picker.resource_selected.connect(func(value, _inspect): DESIGN.inspect_resource(value))
		_details.add_child(picker)
		var award := VBoxContainer.new()
		_details.add_child(award)
		_label(award, "Quantity")
		_spin(award, clip.quantity, func(value): _change(clip, {"quantity": int(value)}, "Set item quantity"), 1)
		var key := LineEdit.new()
		key.placeholder_text = "Unique award ID (optional)"
		key.text = clip.grant_key
		key.custom_minimum_size.x = 230
		key.focus_exited.connect(func():
			if str(clip.grant_key) != key.text: _change(clip, {"grant_key": StringName(key.text)}, "Set award ID")
		)
		award.add_child(key)
		_label(_details, "Pauses all tracks for the item card, then resumes. Custom presentation scene: Advanced.")
	else:
		var key := LineEdit.new()
		key.placeholder_text = "Event name" if clip.kind == PSXClip.Kind.EVENT else "Flag name"
		key.text = clip.event_name if clip.kind == PSXClip.Kind.EVENT else clip.flag_name
		key.focus_exited.connect(func():
			var property := "event_name" if clip.kind == PSXClip.Kind.EVENT else "flag_name"
			if str(clip.get(property)) != key.text: _change(clip, {property: StringName(key.text)}, "Edit event/flag")
		)
		_details.add_child(key)
		if clip.kind == PSXClip.Kind.FLAG:
			var check := CheckBox.new()
			check.text = "Flag value"
			check.button_pressed = clip.flag_value
			check.toggled.connect(func(v): _change(clip, {"flag_value": v}, "Set flag value"))
			_details.add_child(check)
		else:
			_label(_details, "Add a PSXEventReceiver to the room to play an animation or show/hide a target. Payload is in Advanced.")

func _motion_details(clip: PSXClip) -> void:
	var row := VBoxContainer.new()
	_details.add_child(row)
	var picker := OptionButton.new()
	picker.custom_minimum_size.x = 130
	picker.add_item("Choose target…")
	picker.set_item_metadata(0, &"")
	for id in _preview.bindings:
		if _compatible(clip, _preview.bindings[id]):
			picker.add_item(str(id))
			picker.set_item_metadata(picker.item_count - 1, id)
			if id == clip.target_id: picker.select(picker.item_count - 1)
	picker.item_selected.connect(func(index):
		var id: StringName = picker.get_item_metadata(index)
		var node: Node = _preview.bindings.get(id)
		if node != null:
			var values := MODEL.capture(clip, node, false)
			values.merge(MODEL.capture(clip, node, true))
			values["target_id"] = id
			_change(clip, values, "Bind timeline target", true)
	)
	row.add_child(picker)
	_button(row, "Use selected node", _use_selected)
	_button(row, "Select target", _select_target)
	var easing := OptionButton.new()
	for value in PSXClip.Easing.keys(): easing.add_item(value.capitalize())
	easing.select(clip.easing)
	easing.item_selected.connect(func(index): _change(clip, {"easing": index}, "Change motion easing"))
	row.add_child(easing)
	var poses := HFlowContainer.new()
	_details.add_child(poses)
	_button(poses, "Capture start", func(): _capture(false))
	_button(poses, "Capture end", func(): _capture(true))
	_button(poses, "Place at start", func(): _place(false))
	_button(poses, "Place at end", func(): _place(true))
	_label(_details, "Move/rotate the target with the 2D/3D editor gizmos, then capture. Camera zoom/FOV is captured too.")

func _scene_target() -> Node:
	var root := EditorInterface.get_edited_scene_root()
	if root == null or _segment() == null or root.scene_file_path != _segment().room_path:
		_status.text = "Open this segment's room first."
		return null
	if _clip() == null:
		return null
	var node: Node = MODEL.targets(root).get(_clip().target_id)
	if node == null:
		_status.text = "Target missing/ambiguous. Select a node and use 'Use selected node'."
	return node

func _select_target() -> void:
	var node := _scene_target()
	if node == null: return
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(node)
	DESIGN.inspect_node(node)
	EditorInterface.set_main_screen_editor("3D" if node is Node3D else "2D")

func _use_selected() -> void:
	var clip := _clip()
	var root := EditorInterface.get_edited_scene_root()
	var nodes := EditorInterface.get_selection().get_selected_nodes()
	if clip == null or root == null or root.scene_file_path != _segment().room_path or nodes.size() != 1 or not _compatible(clip, nodes[0]):
		_status.text = "Open this room and select one compatible camera or character node."
		return
	var node: Node = nodes[0]
	var id := StringName(node.get_meta("psx_id", ""))
	if id == &"":
		var bindings := MODEL.targets(root)
		var stem := str(node.name).to_snake_case()
		id = StringName(stem)
		var suffix := 2
		while bindings.has(id):
			id = StringName(stem + "_%d" % suffix)
			suffix += 1
		undo.create_action("Assign cutscene target ID", UndoRedo.MERGE_DISABLE, node)
		undo.add_do_method(node, "set_meta", "psx_id", id)
		undo.add_undo_method(node, "remove_meta", "psx_id")
		undo.commit_action()
		EditorInterface.mark_scene_as_unsaved()
	var values := MODEL.capture(clip, node, false)
	values.merge(MODEL.capture(clip, node, true))
	values["target_id"] = id
	_change(clip, values, "Bind selected timeline target", true)
	_status.text = "Bound " + id + ". Save the room, then Reload preview to include new IDs/nodes."

func _capture(end: bool) -> void:
	var node := _scene_target()
	if node != null:
		_change(_clip(), MODEL.capture(_clip(), node, end), "Capture motion endpoint", true)
		_seek(_clip().end_time() if end else _clip().start)

func _place(end: bool) -> void:
	var node := _scene_target()
	var clip := _clip()
	if node == null: return
	var before := MODEL.pose(node)
	MODEL.apply(clip, node, clip.end_time() if end else clip.start)
	var after := MODEL.pose(node)
	MODEL.restore(node, before)
	undo.create_action("Place cutscene pose", UndoRedo.MERGE_DISABLE, node)
	for key in after:
		undo.add_do_property(node, key, after[key])
		undo.add_undo_property(node, key, before[key])
	undo.commit_action()
	_select_target()

func _reload_preview() -> void:
	_preview.load_segment(_segment())
	_show_details()
	_seek(playhead)

func _seek(value: float) -> void:
	playhead = clampf(value, 0, _segment().length()) if _segment() != null else 0.0
	_board.playhead = playhead
	_board.queue_redraw()
	_preview.seek(playhead)
	_play_button.text = "Pause preview" if _playing else "Play preview"

func _toggle_play() -> void:
	if _segment() == null: return
	if playhead >= _segment().length(): _seek(0)
	_playing = not _playing
	_seek(playhead)

func _process(delta: float) -> void:
	if not _playing or not is_visible_in_tree() or _segment() == null: return
	var next := playhead + delta
	if next >= _segment().length():
		if segment_index + 1 < sequence.segments.size():
			_choose_segment(segment_index + 1)
			_playing = true
		else:
			_playing = false
			_seek(_segment().length())
	else:
		_seek(next)

func _validate() -> void:
	if sequence == null: return
	var issues := MODEL.validate(sequence)
	_status.text = "Valid: all rooms, targets, timings and channel overlaps checked." if issues.is_empty() else "\n".join(issues)

func _save() -> void:
	if sequence == null: return
	if sequence.resource_path.is_empty() or sequence.resource_path.contains("::"):
		_save_dialog.current_path = "res://cutscene.tres"
		_save_dialog.popup_centered_ratio(0.65)
	else:
		_save_at(sequence.resource_path)

func _save_at(path: String) -> void:
	var result := ResourceSaver.save(sequence, path, ResourceSaver.FLAG_CHANGE_PATH)
	_status.text = "Saved " + path if result == OK else "Save failed: " + error_string(result)
	EditorInterface.get_resource_filesystem().scan()

func _open_sequence(path: String) -> void:
	var value := load(path) as PSXSequence
	if value != null:
		edit(value)
	else:
		_status.text = "Choose a PSXSequence resource."

func _dialog(mode: EditorFileDialog.FileMode, filter: String, callback: Callable) -> EditorFileDialog:
	var dialog := EditorFileDialog.new()
	dialog.file_mode = mode
	dialog.add_filter(filter)
	dialog.file_selected.connect(callback)
	add_child(dialog)
	return dialog

func _button(parent: Node, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _label(parent: Node, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 12)
	parent.add_child(label)

func _spin(parent: Node, value: float, callback: Callable, minimum: float) -> void:
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = 3600
	spin.step = 0.1
	spin.value = value
	spin.custom_minimum_size.x = 86
	spin.value_changed.connect(callback)
	parent.add_child(spin)

func _set_transition(style: int, seconds: float) -> void:
	if _updating or _segment() == null: return
	var profile := _segment().transition.duplicate() as PSXTransition if _segment().transition != null else PSXTransition.new()
	profile.style = style as PSXTransition.Style
	profile.duration = seconds
	_change(_segment(), {"transition": profile}, "Change room transition")
