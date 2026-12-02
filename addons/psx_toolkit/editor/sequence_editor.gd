@tool
extends VBoxContainer
const DESIGN = preload("res://addons/psx_toolkit/editor/ui.gd")
## Sequential command strip. AnimationPlayer owns detailed room-local keyframes.

var sequence: PSXSequence
var undo: EditorUndoRedoManager
var selected: int = -1
var _title: Label
var _clips: HBoxContainer
var _kind: OptionButton
var _status: Label
var _save_dialog: EditorFileDialog

func _ready() -> void:
	custom_minimum_size.y = 190
	var bar := HBoxContainer.new()
	add_child(bar)
	_title = Label.new()
	_title.text = "Select a PSXSequence resource or create one in the PSX Toolkit dock."
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_title)
	_button(bar, "Save sequence", _save)
	_button(bar, "Refresh", refresh)
	var tools := HBoxContainer.new()
	add_child(tools)
	_kind = OptionButton.new()
	for key in PSXStep.Kind.keys():
		_kind.add_item(key.capitalize())
	tools.add_child(_kind)
	_button(tools, "Add command", _add)
	_button(tools, "Move left", func(): _move(-1))
	_button(tools, "Move right", func(): _move(1))
	_button(tools, "Remove", _remove)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 94
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_clips = HBoxContainer.new()
	scroll.add_child(_clips)
	_status = Label.new()
	_status.text = "Select a command to edit its fields in the Inspector. Dialogue and animation have variable lengths."
	add_child(_status)
	_save_dialog = EditorFileDialog.new()
	_save_dialog.file_mode = EditorFileDialog.FILE_MODE_SAVE_FILE
	_save_dialog.add_filter("*.tres", "Sequence resource")
	_save_dialog.file_selected.connect(_save_at)
	add_child(_save_dialog)

func edit(value: PSXSequence) -> void:
	sequence = value
	selected = -1
	refresh()

func refresh() -> void:
	if _clips == null:
		return
	for child in _clips.get_children():
		_clips.remove_child(child)
		child.queue_free()
	if sequence == null:
		return
	_title.text = sequence.title
	for index in sequence.steps.size():
		var step := sequence.steps[index]
		var button := Button.new()
		var timing := "until done"
		var width := 110.0
		if step != null and step.kind in [PSXStep.Kind.WAIT, PSXStep.Kind.CAMERA, PSXStep.Kind.CHANGE_ROOM]:
			timing = "%.2fs" % step.duration
			width = clampf(step.duration * 50, 110, 260)
		elif step != null and step.kind in [PSXStep.Kind.SET_FLAG, PSXStep.Kind.EVENT]:
			timing = "instant"
		button.text = "%02d  %s\n%s" % [index + 1, step.caption() if step != null else "Empty", timing]
		button.custom_minimum_size = Vector2(width, 70)
		button.toggle_mode = true
		button.button_pressed = index == selected
		button.pressed.connect(_select.bind(index))
		_clips.add_child(button)

func _select(index: int) -> void:
	selected = index
	if sequence.steps[index] != null:
		DESIGN.inspect_resource(sequence.steps[index])
	refresh()

func _replace_steps(next: Array[PSXStep], action: String) -> void:
	undo.create_action(action, UndoRedo.MERGE_DISABLE, sequence)
	undo.add_do_property(sequence, "steps", next)
	undo.add_undo_property(sequence, "steps", sequence.steps.duplicate())
	undo.add_do_method(sequence, "emit_changed")
	undo.add_undo_method(sequence, "emit_changed")
	undo.add_do_method(self, "refresh")
	undo.add_undo_method(self, "refresh")
	undo.commit_action()
	_status.text = "Unsaved changes. Save sequence to keep them."

func _add() -> void:
	if sequence == null:
		return
	var next: Array[PSXStep] = sequence.steps.duplicate()
	var step := PSXStep.new()
	step.kind = _kind.selected as PSXStep.Kind
	next.append(step)
	_replace_steps(next, "Add sequence command")
	_select(next.size() - 1)

func _move(offset: int) -> void:
	if sequence == null or selected < 0 or selected >= sequence.steps.size():
		return
	var destination := selected + offset
	if destination < 0 or destination >= sequence.steps.size():
		return
	var next: Array[PSXStep] = sequence.steps.duplicate()
	var step := next[selected]
	next.remove_at(selected)
	next.insert(destination, step)
	selected = destination
	_replace_steps(next, "Move sequence command")

func _remove() -> void:
	if sequence == null or selected < 0 or selected >= sequence.steps.size():
		return
	var next: Array[PSXStep] = sequence.steps.duplicate()
	next.remove_at(selected)
	selected = -1
	_replace_steps(next, "Remove sequence command")

func _save() -> void:
	if sequence == null:
		return
	if sequence.resource_path.is_empty() or sequence.resource_path.contains("::"):
		_save_dialog.current_path = "res://new_sequence.tres"
		_save_dialog.popup_centered_ratio(0.6)
	else:
		_save_at(sequence.resource_path)

func _save_at(path: String) -> void:
	var result := ResourceSaver.save(sequence, path, ResourceSaver.FLAG_CHANGE_PATH)
	_status.text = "Saved: " + path if result == OK else "Save failed: " + error_string(result)
	EditorInterface.get_resource_filesystem().scan()

func _button(parent: Node, title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(callback)
	parent.add_child(button)
