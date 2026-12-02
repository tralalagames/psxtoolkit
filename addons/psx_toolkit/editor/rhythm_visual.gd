@tool
extends "res://addons/psx_toolkit/editor/rhythm_editor.gd"
const UI = preload("res://addons/psx_toolkit/editor/ui.gd")
var _song: LineEdit
var _offset: SpinBox
var _waveform: TextureRect
var _time: Label
var _heads: HBoxContainer
var _audio_path := ""

func _ready() -> void:
	super._ready()
	var old_settings := bpm.get_parent()
	var actions := get_child(1)
	var hint := get_child(2)
	var scroll := grid.get_parent()
	var body := HBoxContainer.new(); body.size_flags_vertical = SIZE_EXPAND_FILL; add_child(body); move_child(body, 0)
	var main := UI.panel(body, 8)
	var top := UI.toolbar(main); UI.label(top, "BEAT CHART", 11, UI.MUTED); UI.spacer(top)
	_time = UI.label(top, "00:00.00", 12, UI.ACCENT)
	_waveform = TextureRect.new(); _waveform.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _waveform.stretch_mode = TextureRect.STRETCH_SCALE; _waveform.custom_minimum_size.y = 55 * UI.scale(); main.add_child(_waveform)
	actions.reparent(main)
	_heads = HBoxContainer.new(); main.add_child(_heads)
	scroll.reparent(main)
	hint.reparent(main)
	var inspector_scroll := ScrollContainer.new(); inspector_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; inspector_scroll.custom_minimum_size.x = 215 * UI.scale(); body.add_child(inspector_scroll)
	var inspector := UI.panel(inspector_scroll, 14); UI.label(inspector, "SONG & NOTE SETTINGS", 11, UI.MUTED)
	UI.label(inspector, "Song title", 12, UI.MUTED); _song = LineEdit.new(); inspector.add_child(_song)
	_song.focus_exited.connect(func(): if chart != null and chart.title != _song.text: change_property("title", _song.text))
	for pair in [["Tempo / BPM", bpm], ["Lanes", lanes], ["New note hold / beats", hold]]:
		UI.label(inspector, pair[0], 12, UI.MUTED); pair[1].reparent(inspector)
	for child in old_settings.get_children():
		if child is OptionButton: UI.label(inspector, "Snap", 12, UI.MUTED); child.reparent(inspector)
	UI.label(inspector, "Beat offset / seconds", 12, UI.MUTED)
	_offset = SpinBox.new(); _offset.min_value = -30; _offset.max_value = 30; _offset.step = 0.001; inspector.add_child(_offset)
	_offset.value_changed.connect(func(value): if chart != null: change_property("beat_offset_seconds", value))
	UI.label(inspector, "Click to place. Drag note heads to move. Right-click to remove. A positive hold length creates a hold note.", 12, UI.MUTED, true)
	UI.label(inspector, "Preview follows the audio playback position. Save the chart to apply edits in game.", 12, UI.ACCENT, true)
	remove_child(old_settings); old_settings.queue_free()
	refresh()

func refresh() -> void:
	super.refresh()
	if _song == null: return
	UI.clear(_heads)
	if chart == null: _song.text = ""; _waveform.texture = null; return
	_song.text = chart.title; _offset.set_value_no_signal(chart.beat_offset_seconds)
	for i in chart.lanes:
		var label := UI.label(_heads, "Lane %d" % [i + 1], 12, UI.MUTED); label.size_flags_horizontal = SIZE_EXPAND_FILL; label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var audio_path: String = chart.audio.resource_path if chart.audio != null else ""
	if audio_path != _audio_path:
		_audio_path = audio_path; _waveform.texture = null
		if not audio_path.is_empty(): EditorInterface.get_resource_previewer().queue_resource_preview(audio_path, self, "_audio_preview", audio_path)

func _audio_preview(path: String, texture: Texture2D, _small: Texture2D, _data: Variant) -> void:
	if path == _audio_path: _waveform.texture = texture

func _process(_delta: float) -> void:
	if _time == null or not is_visible_in_tree(): return
	var seconds: float = preview.get_playback_position() if preview.playing else 0.0
	_time.text = "%02d:%05.2f" % [int(seconds / 60), fmod(seconds, 60)]

func button(parent: Node, caption: String, callback: Callable) -> void:
	UI.tool(parent, caption, callback)
