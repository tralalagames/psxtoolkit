@tool
extends "res://addons/psx_toolkit/editor/timeline_editor.gd"
const UI = preload("res://addons/psx_toolkit/editor/ui.gd")
var _room_chips: HBoxContainer
var _timecode: Label
var _transition_popup: PopupPanel
var _remove_confirmation: ConfirmationDialog

func _ready() -> void:
	super._ready()
	_modern.size_flags_vertical = SIZE_EXPAND_FILL
	var top := _title.get_parent()
	UI.button(top, "New cutscene", "plus", func(): edit(PSXSequence.new()), true)
	var room_bar := _rooms.get_parent()
	_rooms.hide()
	var room_scroll := ScrollContainer.new(); room_scroll.size_flags_horizontal = SIZE_EXPAND_FILL; room_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO; room_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	room_bar.add_child(room_scroll); room_bar.move_child(room_scroll, 0)
	_room_chips = HBoxContainer.new(); room_scroll.add_child(_room_chips)
	_transition_popup = PopupPanel.new(); add_child(_transition_popup)
	var transition_bar := _transition_style.get_parent()
	transition_bar.reparent(_transition_popup)
	# The popup has a small form rather than a line of controls spanning the editor.
	var transition_form := VBoxContainer.new(); _transition_popup.add_child(transition_form)
	for control in transition_bar.get_children(): control.reparent(transition_form)
	_transition_popup.remove_child(transition_bar); transition_bar.queue_free()
	UI.button(room_bar, "Room transition: fade, dissolve or crack and fall", "dissolve", func(): _transition_popup.popup_centered(Vector2i(330, 220) * UI.scale()), true)
	_room_info.clip_text = true
	var body := _preview.get_parent(); body.size_flags_vertical = SIZE_EXPAND_FILL
	var board_scroll := _board.get_parent()
	var old_right := board_scroll.get_parent()
	var left := VBoxContainer.new(); left.size_flags_horizontal = SIZE_EXPAND_FILL; body.add_child(left)
	var preview_panel := UI.panel(left, 8); preview_panel.get_parent().size_flags_vertical = SIZE_EXPAND_FILL
	UI.label(preview_panel, "CAMERA PREVIEW   /   426 × 240", 10, UI.MUTED)
	_preview.reparent(preview_panel); _preview.size_flags_vertical = SIZE_EXPAND_FILL
	var transport := HFlowContainer.new(); left.add_child(transport)
	UI.button(transport, "Rewind to start", "rewind", func(): _playing = false; _seek(0), true)
	_play_button.reparent(transport)
	UI.button(transport, "Stop preview", "stop", func(): _playing = false; _seek(0), true)
	_timecode = UI.label(transport, "00:00.00", 12, UI.ACCENT)
	UI.spacer(transport)
	for entry in [["Camera motion", "camera", 0], ["Character motion", "person", 1], ["Dialogue", "dialogue", 2], ["Event", "bolt", 3], ["Flag", "flag", 4], ["Give item", "gift", 5]]:
		UI.button(transport, "Add " + entry[0] + " at playhead", entry[1], func(): _kind.select(entry[2]); _add_clip(), true)
	var clip_bar := _kind.get_parent()
	_kind.reparent(_modern); _kind.hide()
	for child in clip_bar.get_children():
		if child is Button and child.tooltip_text == "+ Clip at playhead": child.queue_free()
	for control in clip_bar.get_children():
		if not control.is_queued_for_deletion(): control.reparent(transport)
	clip_bar.get_parent().remove_child(clip_bar); clip_bar.queue_free()
	board_scroll.reparent(left); board_scroll.custom_minimum_size = Vector2(0, 180 * UI.scale()); board_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_board.size_flags_horizontal = SIZE_EXPAND_FILL
	var inspector_scroll := ScrollContainer.new(); inspector_scroll.custom_minimum_size.x = 235 * UI.scale(); inspector_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; body.add_child(inspector_scroll)
	var inspector := UI.panel(inspector_scroll, 14); UI.label(inspector, "CLIP INSPECTOR", 11, UI.MUTED)
	_details.reparent(inspector)
	body.remove_child(old_right); old_right.queue_free()
	_status.reparent(left)
	_status.autowrap_mode = TextServer.AUTOWRAP_OFF; _status.clip_text = true; _status.add_theme_font_size_override("font_size", roundi(11 * UI.scale()))
	_room_info.tooltip_text = "Camera holds its last pose → transition covers view → next room loads → sequence resumes"
	_remove_confirmation = ConfirmationDialog.new(); _remove_confirmation.title = "Remove room segment?"; _remove_confirmation.ok_button_text = "Remove segment"; _remove_confirmation.confirmed.connect(_confirmed_remove); add_child(_remove_confirmation)
	edit(PSXSequence.new())

func _refresh(details := true) -> void:
	super._refresh(details)
	if _room_chips == null: return
	UI.clear(_room_chips)
	if sequence != null:
		for i in sequence.segments.size():
			var segment := sequence.segments[i]
			if i > 0: UI.button(_room_chips, "Edit room transition", "dissolve", func(): _choose_segment(i); _transition_popup.popup_centered(Vector2i(330,220) * UI.scale()), true)
			var chip := UI.button(_room_chips, "%02d  %s" % [i + 1, segment.title], "cube", func(): _choose_segment(i))
			chip.toggle_mode = true; chip.set_pressed_no_signal(i == segment_index)
			chip.tooltip_text = segment.room_path

func _seek(value: float) -> void:
	super._seek(value)
	_play_button.text = ""
	_play_button.icon = UI.icon("pause" if _playing else "play")
	_play_button.tooltip_text = "Pause preview" if _playing else "Play preview"
	if _timecode != null: _timecode.text = "%02d:%05.2f" % [int(playhead / 60), fmod(playhead,60)]

func _remove_segment() -> void:
	if _segment() == null: return
	_remove_confirmation.dialog_text = "Remove ‘%s’ and its clips from this sequence?\nThe room scene stays in your project. Undo restores this segment." % _segment().title
	_remove_confirmation.popup_centered(Vector2i(420, 160) * UI.scale())

func _button(parent: Node, caption: String, callback: Callable) -> Button:
	var special := {"+ Room":"room-add", "Remove room":"room-remove", "Earlier":"undo", "Later":"redo", "Capture start":"target", "Capture end":"target", "Place at start":"move", "Place at end":"move", "Select target":"target", "Use selected node":"person", "Room settings":"settings", "Open room":"external"}
	if special.has(caption): return UI.button(parent, caption, special[caption], callback, true)
	return UI.tool(parent, caption, callback)

func _label(parent: Node, caption: String) -> void:
	UI.label(parent, caption, 12, UI.MUTED, true)

func _confirmed_remove() -> void:
	super._remove_segment()
