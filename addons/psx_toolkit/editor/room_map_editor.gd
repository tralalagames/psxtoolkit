@tool
extends VBoxContainer
const DESIGN = preload("res://addons/psx_toolkit/editor/ui.gd")
var world: PSXStageWorld
var canvas: Control
var status: Label
var undo: EditorUndoRedoManager
var chosen: PSXStageNode
var values := {}
var syncing := false
func _ready() -> void:
	var title := Label.new(); title.text = "ROOM MAP / Drag rooms onto a shared grid. Travel doors remain authored in their scenes."; add_child(title)
	var controls := HBoxContainer.new(); add_child(controls)
	for key in ["X", "Y", "Width", "Height"]:
		var label := Label.new(); label.text = key; controls.add_child(label)
		var spin := SpinBox.new(); spin.min_value = -100 if key in ["X", "Y"] else 1; spin.max_value = 100; spin.value = 1; values[key] = spin; controls.add_child(spin); spin.value_changed.connect(func(_v): _resize())
	var inspect := Button.new(); inspect.text = "Inspect room definition"; inspect.pressed.connect(func():
		if chosen != null: DESIGN.inspect_resource(chosen)
	); controls.add_child(inspect)
	var save := Button.new(); save.text = "Save map"; save.pressed.connect(save_map); controls.add_child(save)
	var scroll := ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; add_child(scroll)
	canvas = preload("res://addons/psx_toolkit/editor/room_map_canvas.gd").new(); scroll.add_child(canvas)
	canvas.selected.connect(select); canvas.moved.connect(_moved)
	status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(status)
func edit(value: PSXStageWorld) -> void:
	world = value; canvas.world = world; canvas.queue_redraw()
	if world != null and not world.nodes.is_empty(): select(world.nodes[0])
func select(entry: PSXStageNode) -> void:
	chosen = entry; canvas.chosen = entry; syncing = true
	values.X.value = entry.map_position.x; values.Y.value = entry.map_position.y; values.Width.value = entry.map_size.x; values.Height.value = entry.map_size.y
	syncing = false; canvas.queue_redraw(); _validate()
func _moved(entry: PSXStageNode, old: Vector2i, next: Vector2i) -> void:
	entry.map_position = old
	if undo != null:
		undo.create_action("Move map room"); undo.add_do_property(entry, "map_position", next); undo.add_undo_property(entry, "map_position", old); undo.add_do_method(self, "select", entry); undo.add_undo_method(self, "select", entry); undo.commit_action()
	else: entry.map_position = next; select(entry)
func _resize() -> void:
	if syncing or chosen == null: return
	var at := Vector2i(values.X.value, values.Y.value); var extent := Vector2i(values.Width.value, values.Height.value)
	if undo != null:
		undo.create_action("Resize map room"); undo.add_do_property(chosen, "map_position", at); undo.add_undo_property(chosen, "map_position", chosen.map_position); undo.add_do_property(chosen, "map_size", extent); undo.add_undo_property(chosen, "map_size", chosen.map_size); undo.add_do_method(self, "select", chosen); undo.add_undo_method(self, "select", chosen); undo.commit_action()
	else: chosen.map_position = at; chosen.map_size = extent; select(chosen)
func _validate() -> void:
	var issues: Array[String] = []
	for i in world.nodes.size():
		for j in range(i + 1, world.nodes.size()):
			if world.nodes[i].map_rect().intersects(world.nodes[j].map_rect()): issues.append("Overlapping rooms: " + world.nodes[i].title + " / " + world.nodes[j].title)
	for route in world.routes:
		var a := world.node(route.from); var b := world.node(route.to)
		if a != null and b != null and preload("res://addons/psx_toolkit/primers/side_scroller/minimap.gd").doorway(a.map_rect(), b.map_rect()).is_empty(): issues.append("Connected rooms should share a wall: " + a.title + " / " + b.title)
	status.text = "\n".join(issues) if not issues.is_empty() else "Connected room footprints are ready. Unvisited rooms remain hidden during play."
func save_map() -> void:
	if world != null: status.text = "Map saved." if ResourceSaver.save(world, world.resource_path) == OK else "Could not save the map."
