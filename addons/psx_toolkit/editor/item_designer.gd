@tool
extends HSplitContainer
const DESIGN = preload("res://addons/psx_toolkit/editor/ui.gd")
signal item_saved(item: PSXItem)
signal place_requested(item: PSXItem)
const LIB = preload("res://addons/psx_toolkit/editor/item_library.gd")
var game: PSXGameDefinition
var list: ItemList
var form: GridContainer
var fields := {}
var paths: Array[String] = []
var draft := {}
var editing_path := ""
var status: Label
var icon_dialog: EditorFileDialog
var preview: TextureRect
var quantity: SpinBox
var place_button: Button
func _ready() -> void:
	var left := VBoxContainer.new(); left.custom_minimum_size.x = 240; add_child(left)
	var title := Label.new(); title.text = "ITEM LIBRARY"; left.add_child(title)
	var create := Button.new(); create.text = "New item"; create.pressed.connect(_new); left.add_child(create)
	list = ItemList.new(); list.size_flags_vertical = Control.SIZE_EXPAND_FILL; list.item_selected.connect(_select); left.add_child(list)
	var right := VBoxContainer.new(); right.size_flags_horizontal = Control.SIZE_EXPAND_FILL; add_child(right)
	var scroll := ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; right.add_child(scroll)
	form = GridContainer.new(); form.columns = 2; form.size_flags_horizontal = Control.SIZE_EXPAND_FILL; form.add_theme_constant_override("h_separation", 16); form.add_theme_constant_override("v_separation", 10); scroll.add_child(form)
	var actions := HBoxContainer.new(); right.add_child(actions)
	_button(actions, "Save item", _save)
	_button(actions, "Inspect resource", func():
		if not editing_path.is_empty(): DESIGN.inspect_resource(load(editing_path))
	)
	place_button = _button(actions, "Place pickup in room", func():
		if editing_path.is_empty(): status.text = "Save the item before placing it."
		else: place_requested.emit(load(editing_path))
	)
	var starter := HBoxContainer.new(); right.add_child(starter)
	quantity = SpinBox.new(); quantity.min_value = 1; quantity.max_value = 99999; starter.add_child(quantity)
	_button(starter, "Add / update starting inventory", _starting)
	status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; right.add_child(status)
	icon_dialog = EditorFileDialog.new(); icon_dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE; icon_dialog.access = EditorFileDialog.ACCESS_RESOURCES
	for filter in ["*.png ; PNG", "*.svg ; SVG", "*.webp ; WebP", "*.jpg ; JPEG", "*.tres ; Texture resource"]: icon_dialog.add_filter(filter)
	icon_dialog.file_selected.connect(func(path: String): fields.icon.text = path; _preview_icon())
	add_child(icon_dialog)
	refresh()
func edit_game(value: PSXGameDefinition) -> void:
	game = value
	if is_node_ready(): refresh()
func refresh() -> void:
	list.clear(); paths.clear()
	if game != null:
		paths = LIB.files(game)
		for path in paths:
			var item: PSXItem = load(path); list.add_item(item.display_name, item.icon)
	_new()
func _new() -> void:
	editing_path = ""; draft = LIB.describe(PSXItem.new()); draft.id = ""; draft.name = ""; draft.stack_limit = 1
	_render()
func _select(index: int) -> void:
	editing_path = paths[index]; draft = LIB.describe(load(editing_path))
	if game.genre in ["survival_horror", "action_rpg", "roam_platformer", "stealth_shooter", "action_3d", "fps", "dungeon"]:
		var profile: PSXHorrorProfile = load(game.combat_profile_path()); draft.stack_limit = profile.limit(StringName(draft.id))
	_render()
func _row(title: String, control: Control) -> void:
	var label := Label.new(); label.text = title; form.add_child(label); control.size_flags_horizontal = Control.SIZE_EXPAND_FILL; form.add_child(control)
func _text(key: String, title: String, multiline := false) -> void:
	var edit: Control = TextEdit.new() if multiline else LineEdit.new()
	edit.text = str(draft.get(key, "")); fields[key] = edit
	if multiline: edit.custom_minimum_size.y = 76
	_row(title, edit)
func _number(key: String, title: String, minimum := 0.0, maximum := 999.0, step := 1.0) -> void:
	var edit := SpinBox.new(); edit.min_value = minimum; edit.max_value = maximum; edit.step = step; edit.value = float(draft.get(key, minimum)); fields[key] = edit; _row(title, edit)
func _choice(key: String, title: String, choices: Array, selected: int) -> void:
	var edit := OptionButton.new()
	for value in choices: edit.add_item(str(value))
	edit.selected = maxi(0, selected); fields[key] = edit; _row(title, edit)
func _render() -> void:
	for child in form.get_children(): form.remove_child(child); child.queue_free()
	fields.clear()
	if game == null: status.text = "Create or choose a game first."; return
	place_button.visible = not game.is_session() and game.genre != "tactics"
	_text("id", "Stable item ID"); fields.id.editable = editing_path.is_empty()
	_text("name", "Display name"); _text("description", "Description", true)
	_choice("type", "Item type", LIB.types(game), LIB.types(game).find(draft.type))
	fields.type.item_selected.connect(func(_index): _collect(); _render())
	_text("icon", "Inventory icon")
	fields.icon.text_changed.connect(func(_path): _preview_icon())
	var icon_row := HBoxContainer.new(); preview = TextureRect.new(); preview.custom_minimum_size = Vector2(64, 64); preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; icon_row.add_child(preview)
	_button(icon_row, "Choose icon…", func(): icon_dialog.popup_centered_ratio(0.65))
	_button(icon_row, "Clear", func(): fields.icon.text = ""; _preview_icon())
	_row("Preview", icon_row); _preview_icon()
	if draft.type in ["Weapon", "Ability"]:
		_number("attack", "Attack / damage", 1)
		if draft.type == "Weapon" and (game.is_side() or game.genre == "platformer_3d"): _choice("weapon_mode", "Attack type", ["Melee sword", "Projectile gun"], int(draft.weapon_mode))
		if not game.is_rpg() and game.genre != "brawler" and (game.genre != "adventure" or draft.type == "Ability"): _number("rate", "Seconds between uses", 0.05, 10, 0.05)
		if game.genre == "brawler": _number("range", "Attack reach (pixels)", 1, 120)
		if game.genre == "adventure" and draft.type == "Weapon": _number("charged_attack", "Charged attack damage", 1)
		if game.genre == "dungeon":
			if draft.type == "Weapon":
				_number("range", "Reach (metres)", 0.5, 10, 0.1); _number("stamina_cost", "Stamina per swing", 0, 999)
			else: _number("mana_cost", "Mana per cast", 0, 999)
		if game.genre in ["survival_horror", "action_rpg", "action_3d", "fps"]:
			_number("range", "Range (metres)", 1, 100); _text("ammo", "Ammo item ID (blank = unlimited)")
			var automatic := CheckBox.new(); automatic.text = "Hold to fire"; automatic.button_pressed = draft.automatic; fields.automatic = automatic; _row("Automatic", automatic)
		if game.genre == "fps":
			if not draft.has("magazine"): draft.magazine = 12; draft.reload_seconds = 1.2
			_number("magazine", "Magazine size (0 = reserve)", 0, 200)
			_number("reload_seconds", "Reload seconds", 0.1, 10, 0.05)
	if draft.type == "Armor" or (game.is_rpg() and draft.type == "Weapon"): _number("defense", "Defense", 0, 99 if game.is_rpg() else 10)
	if game.is_rpg() and draft.type in ["Weapon", "Armor"]: _number("magic", "Magic bonus", 0, 99); _number("speed", "Speed bonus", 0, 99)
	if draft.type == "Consumable":
		_choice("effect", "Use effect", LIB.effects(game), int(draft.effect)); _number("amount", "Effect amount", 1)
	if game.genre in ["survival_horror", "action_rpg", "roam_platformer", "stealth_shooter", "action_3d", "fps", "dungeon"]: _number("stack_limit", "Maximum per stack", 1, 99999)
	status.text = "New item" if editing_path.is_empty() else editing_path
func _preview_icon() -> void:
	var path: String = fields.icon.text
	preview.texture = load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null
func _collect() -> void:
	for key in fields:
		var control: Control = fields[key]
		if control is OptionButton: draft[key] = control.get_item_text(control.selected) if key == "type" else control.selected
		elif control is SpinBox: draft[key] = control.value
		elif control is CheckBox: draft[key] = control.button_pressed
		else: draft[key] = control.text
func _save() -> void:
	if game == null: return
	_collect()
	var result := LIB.save_item(game, draft, editing_path)
	if not result.ok: status.text = result.error; return
	editing_path = result.path
	paths = LIB.files(game); list.clear()
	for path in paths:
		var item: PSXItem = load(path); list.add_item(item.display_name, item.icon)
	list.select(paths.find(editing_path)); fields.id.editable = false; status.text = "Saved " + result.path
	item_saved.emit(result.item)
func _starting() -> void:
	if editing_path.is_empty(): status.text = "Save the item first."; return
	var result := LIB.add_starting(game, load(editing_path), int(quantity.value))
	status.text = "Starting inventory updated. New games receive this item." if result.ok else result.error
func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new(); button.text = text; button.pressed.connect(action); parent.add_child(button); return button


