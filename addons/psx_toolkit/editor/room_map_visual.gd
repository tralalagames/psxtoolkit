@tool
extends "res://addons/psx_toolkit/editor/room_map_editor.gd"
const UI = preload("res://addons/psx_toolkit/editor/ui.gd")
var _room_title: Label
func _ready() -> void:
	super._ready()
	var old_title := get_child(0); old_title.hide()
	var old_controls: Node = values.X.get_parent()
	var scroll := canvas.get_parent()
	var body := HBoxContainer.new(); body.size_flags_vertical = SIZE_EXPAND_FILL; add_child(body); move_child(body, 0)
	var main := UI.panel(body, 8); var toolbar := UI.toolbar(main)
	UI.label(toolbar, "CONNECTED WORLD MAP", 11, UI.MUTED); UI.spacer(toolbar)
	UI.button(toolbar, "Inspect room definition", "external", func(): if chosen != null: UI.inspect_resource(chosen), true)
	UI.button(toolbar, "Open selected room", "cube", func():
		if chosen != null and ResourceLoader.exists(chosen.scene_path): EditorInterface.open_scene_from_path(chosen.scene_path); EditorInterface.set_main_screen_editor("2D")
	, true)
	UI.button(toolbar, "Save map", "save", save_map, true)
	scroll.reparent(main); scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	var inspector_scroll := ScrollContainer.new(); inspector_scroll.custom_minimum_size.x = 215 * UI.scale(); inspector_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; body.add_child(inspector_scroll)
	var inspector := UI.panel(inspector_scroll, 14); UI.label(inspector, "ROOM FOOTPRINT", 11, UI.MUTED)
	_room_title = UI.label(inspector, "Select a room", 17, UI.TEXT, true)
	for key in ["X", "Y", "Width", "Height"]:
		UI.label(inspector, key + " · grid cells", 12, UI.MUTED); values[key].reparent(inspector)
	UI.label(inspector, "Drag rooms to place them on a shared grid. Connected doors should share an edge.", 12, UI.MUTED, true)
	UI.label(inspector, "Unvisited rooms stay hidden in game. The player opens the full map with its configured map action.", 12, UI.ACCENT, true)
	remove_child(old_controls); old_controls.queue_free()

func select(entry: PSXStageNode) -> void:
	super.select(entry)
	if _room_title != null: _room_title.text = entry.title

