@tool
extends "res://addons/psx_toolkit/editor/item_designer.gd"
const UI = preload("res://addons/psx_toolkit/editor/ui.gd")
var _card: VBoxContainer
var _card_icon: TextureRect
var _card_name: Label
var _card_description: Label
var _card_stats: Label
var _search: LineEdit
var _filtered: Array[int] = []

func _ready() -> void:
	super._ready()
	var library := list.get_parent(); library.custom_minimum_size.x = 175 * UI.scale()
	list.fixed_icon_size = Vector2i(32, 32) * UI.scale(); list.icon_mode = ItemList.ICON_MODE_LEFT
	_search = LineEdit.new(); _search.placeholder_text = "Find an item…"; _search.right_icon = UI.icon("search"); library.add_child(_search); library.move_child(_search, 2)
	_search.text_changed.connect(_filter_items)
	var right := form.get_parent().get_parent()
	var scroll := form.get_parent(); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := HBoxContainer.new(); body.size_flags_vertical = SIZE_EXPAND_FILL; right.add_child(body); right.move_child(body, 0)
	var main := UI.panel(body, 16); main.get_parent().size_flags_vertical = SIZE_EXPAND_FILL
	scroll.reparent(main); scroll.size_flags_horizontal = SIZE_EXPAND_FILL; form.columns = 1
	var side := ScrollContainer.new(); side.custom_minimum_size.x = 210 * UI.scale(); side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; body.add_child(side)
	_card = UI.panel(side, 14); UI.label(_card, "IN-GAME PREVIEW", 11, UI.MUTED)
	_card_icon = TextureRect.new(); _card_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _card_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; _card_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; _card_icon.custom_minimum_size.y = 110 * UI.scale(); _card.add_child(_card_icon)
	_card_name = UI.label(_card, "New item", 18, Color("e7bd75"), true)
	_card_description = UI.label(_card, "", 12, UI.MUTED, true)
	_card_stats = UI.label(_card, "", 12, UI.TEXT, true)
	UI.label(_card, "Type-specific stats and effects stay editable. Use the item in inventory, pickups and cutscenes.", 11, UI.MUTED, true)
	_render()

func _render() -> void:
	super._render()
	if _card == null or fields.is_empty(): return
	for key in ["name", "description"]:
		if not fields.has(key): continue
		if fields[key] is LineEdit: fields[key].text_changed.connect(func(_value): _update_card())
		elif fields[key] is TextEdit: fields[key].text_changed.connect(_update_card)
	for key in ["attack", "defense", "amount", "magic", "rate"]:
		if fields.has(key): fields[key].value_changed.connect(func(_value): _update_card())
	_update_card()

func _update_card() -> void:
	if _card_icon == null or fields.is_empty(): return
	_card_icon.texture = preview.texture if preview.texture != null else UI.icon("bag")
	_card_name.text = fields.name.text if not fields.name.text.is_empty() else "New item"
	_card_description.text = fields.description.text
	var lines: Array[String] = [fields.type.get_item_text(fields.type.selected)]
	for key in ["attack", "defense", "amount", "magic", "rate"]:
		if fields.has(key): lines.append(key.capitalize() + "   " + str(fields[key].value))
	_card_stats.text = "\n".join(lines)

func _preview_icon() -> void:
	super._preview_icon()
	_update_card()

func _filter_items(query: String) -> void:
	list.clear(); _filtered.clear()
	for i in paths.size():
		var item: PSXItem = load(paths[i])
		if query.is_empty() or query.to_lower() in item.display_name.to_lower() or query.to_lower() in str(item.id).to_lower():
			_filtered.append(i); list.add_item(item.display_name, item.icon)

func _select(index: int) -> void:
	super._select(_filtered[index] if _search != null and not _search.text.is_empty() else index)

func refresh() -> void:
	if _search != null: _search.text = ""
	super.refresh()

func _save() -> void:
	if _search != null: _search.text = ""
	super._save()

func _button(parent: Node, caption: String, action: Callable) -> Button:
	var primary := caption in ["Save item", "New item", "Place pickup in room"]
	if primary: return UI.button(parent, caption, "save" if caption == "Save item" else "plus" if caption == "New item" else "cube", action, false, caption == "Save item")
	return UI.tool(parent, caption, action)
