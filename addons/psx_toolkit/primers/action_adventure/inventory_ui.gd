extends CanvasLayer
var actor: Node
var toggle_action: StringName = &"adv_inventory"
var view: PSXInventoryView
var screen: Control
var previous_lock := false
var _content: Control
var _footer: Label
func _ready() -> void:
	layer = 90
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.02, 0.04, 0.85)
	screen.add_child(shade)
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(_content)
	view = PSXInventoryView.new()
	view.layout = actor.inventory.layout if actor.inventory.layout != null else PSXInventoryLayout.create()
	view.provider = actor.inventory
	_content.add_child(view)
	view.equip_requested.connect(func(item: PSXItem, slot: StringName):
		if actor.inventory.equip(slot, item.id):
			view.rebuild()
			view.focus_first()
	)
	var close_hint := Label.new()
	_footer = close_hint
	close_hint.text = "Enter/A: equip   " + actor.input_source.hint(toggle_action) + ": close"
	close_hint.add_theme_font_size_override("font_size", 8)
	close_hint.position = Vector2(8, view.layout.canvas_size.y - 10)
	# Footer is a sibling so rebuilding the view cannot discard it.
	_content.add_child(close_hint)
	get_viewport().size_changed.connect(_fit)
	_fit()
	screen.hide()
func _fit() -> void:
	if not is_inside_tree(): return
	var extent := get_viewport().get_visible_rect().size
	var factor := minf(extent.x / view.layout.canvas_size.x, extent.y / view.layout.canvas_size.y)
	_content.size = view.layout.canvas_size
	_content.scale = Vector2.ONE * factor
	_content.position = (extent - Vector2(view.layout.canvas_size) * factor) * 0.5
	_footer.position.y = view.layout.canvas_size.y - 10
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(toggle_action) and not event.is_echo():
		var director := get_node("/root/PSX")
		if director.running or director._item_busy or director.transitions.busy: return
		if screen.visible:
			screen.hide()
			director.player_locked = previous_lock
		elif not director.player_locked and not director.running and not director.transitions.busy:
			previous_lock = director.player_locked
			director.player_locked = true
			view.layout = actor.inventory.layout if actor.inventory.layout != null else PSXInventoryLayout.create()
			view.rebuild()
			_fit()
			screen.show()
			view.focus_first()
		get_viewport().set_input_as_handled()

