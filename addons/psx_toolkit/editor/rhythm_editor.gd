@tool
extends VBoxContainer
const DESIGN = preload("res://addons/psx_toolkit/editor/ui.gd")
var chart: PSXRhythmChart
var undo: EditorUndoRedoManager
var grid: Control
var status: Label
var bpm: SpinBox
var lanes: SpinBox
var hold: SpinBox
var preview: AudioStreamPlayer
var file_dialog: EditorFileDialog
func _ready() -> void:
	var toolbar := HBoxContainer.new(); add_child(toolbar)
	var title := Label.new(); title.text = "BEAT CHART"; toolbar.add_child(title)
	bpm = number(toolbar,"BPM",30,300,0.1); lanes = number(toolbar,"Lanes",2,8,1); hold = number(toolbar,"Hold beats",0,16,0.01)
	var snap := OptionButton.new(); toolbar.add_child(snap)
	for caption in ["Snap: 1 beat","Snap: 1/2 beat","Snap: 1/4 beat","Snap: 1/8 beat"]: snap.add_item(caption)
	snap.selected = 2
	bpm.value_changed.connect(func(value): if chart != null: change_property("bpm",value))
	lanes.value_changed.connect(func(value): if chart != null: change_property("lanes",int(value)))
	snap.item_selected.connect(func(index): grid.snap = [1.0,0.5,0.25,0.125][index])
	var actions := HBoxContainer.new(); add_child(actions)
	button(actions,"Choose audio",func(): file_dialog.popup_centered_ratio(0.6))
	button(actions,"Preview / stop",func():
		if preview.playing: preview.stop()
		elif chart != null and chart.audio != null: preview.stream = chart.audio; preview.play()
	)
	button(actions,"Inspect chart",func(): if chart != null: DESIGN.inspect_resource(chart))
	button(actions,"Save chart",save_chart)
	var hint := Label.new(); hint.text = "Click to add a note; drag a note head to move; right-click to remove. Hold beats applies to new notes."; hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(hint)
	var scroll := ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; add_child(scroll)
	grid = preload("res://addons/psx_toolkit/editor/rhythm_grid.gd").new(); grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; scroll.add_child(grid); grid.note_edit.connect(edit_note); grid.note_move.connect(move_note)
	status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(status)
	preview = AudioStreamPlayer.new(); add_child(preview)
	file_dialog = EditorFileDialog.new(); file_dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE; file_dialog.access = EditorFileDialog.ACCESS_RESOURCES
	for filter in ["*.ogg ; Ogg Vorbis","*.wav ; Wave","*.mp3 ; MP3"]: file_dialog.add_filter(filter)
	file_dialog.file_selected.connect(func(path):
		var stream := load(path) as AudioStream
		if stream != null and chart != null: change_property("audio",stream)
	); add_child(file_dialog); refresh()
func edit(value: PSXRhythmChart) -> void:
	if is_instance_valid(preview): preview.stop()
	chart = value
	if is_node_ready(): refresh()
func refresh() -> void:
	grid.chart = chart
	if chart == null: status.text = "Open a rhythm game to edit its chart."; return
	bpm.set_value_no_signal(chart.bpm); lanes.set_value_no_signal(chart.lanes); grid.refresh(); status.text = chart.resource_path + " / " + str(chart.notes.size()) + " notes"
	var error := chart.validate()
	if not error.is_empty(): status.text += "\n" + error
func apply_notes(target: PSXRhythmChart, notes: Array[PSXRhythmNote]) -> void:
	target.notes = notes; target.emit_changed()
	if chart == target: refresh()
func commit_notes(notes: Array[PSXRhythmNote], title: String) -> void:
	if undo == null: apply_notes(chart,notes); return
	undo.create_action(title,UndoRedo.MERGE_DISABLE,chart); undo.add_do_method(self,"apply_notes",chart,notes); undo.add_undo_method(self,"apply_notes",chart,chart.notes.duplicate()); undo.commit_action()
func edit_note(lane: int, beat: float, remove: bool) -> void:
	if chart == null: return
	var notes: Array[PSXRhythmNote] = chart.notes.duplicate(); var index: int = grid.note_at(lane,beat)
	if index >= 0:
		if remove: notes.remove_at(index)
		else: return
	elif not remove:
		var note := PSXRhythmNote.new(); note.lane = lane; note.beat = beat; note.duration = hold.value; notes.append(note)
	else: return
	commit_notes(notes,"Edit rhythm note")
func move_note(index: int, lane: int, beat: float) -> void:
	if chart == null or index < 0 or index >= chart.notes.size(): return
	var notes: Array[PSXRhythmNote] = chart.notes.duplicate(); notes[index] = notes[index].duplicate(); notes[index].lane = lane; notes[index].beat = beat; commit_notes(notes,"Move rhythm note")
func apply_property(target: PSXRhythmChart, key: String, value: Variant) -> void:
	target.set(key,value); target.emit_changed()
	if target == chart: refresh()
func change_property(key: String, value: Variant) -> void:
	if undo == null: apply_property(chart,key,value); return
	undo.create_action("Edit rhythm " + key,UndoRedo.MERGE_ENDS,chart); undo.add_do_method(self,"apply_property",chart,key,value); undo.add_undo_method(self,"apply_property",chart,key,chart.get(key)); undo.commit_action()
func save_chart() -> void:
	if chart == null: return
	var error := chart.validate()
	if not error.is_empty(): status.text = error; return
	var result := ResourceSaver.save(chart,chart.resource_path); status.text = "Chart saved." if result == OK else error_string(result)
func number(parent: Node, title: String, minimum: float, maximum: float, step: float) -> SpinBox:
	var label := Label.new(); label.text = title; parent.add_child(label); var spin := SpinBox.new(); spin.min_value = minimum; spin.max_value = maximum; spin.step = step; parent.add_child(spin); return spin
func button(parent: Node, title: String, action: Callable) -> void:
	var control := Button.new(); control.text = title; control.pressed.connect(action); parent.add_child(control)
