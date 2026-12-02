@tool
extends ConfirmationDialog
signal setup_requested(title: String, genre: String, folder: String, options: Dictionary)
var title_input: LineEdit
var folder_input: LineEdit
var genre: OptionButton
var camera: OptionButton
var formation: OptionButton
var combat_row: HFlowContainer
var attack: Dictionary = {}
var capture: CheckBox
var inventory: CheckBox
var examples: CheckBox
var formation_label: Label
var explanation: Label
var status: Label
var form_scroll: ScrollContainer
func _ready() -> void:
	title = "Welcome to PSX Toolkit"
	min_size = Vector2i(360, 240); get_ok_button().text = "Create game"; dialog_hide_on_ok = false
	# Wrapped labels may briefly report a very tall minimum before layout has a
	# width. A scrolling body keeps that minimum out of the dialog's size, while
	# ConfirmationDialog keeps its action buttons in a separate fixed footer.
	form_scroll = ScrollContainer.new(); form_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; form_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO; add_child(form_scroll)
	var content := VBoxContainer.new(); content.size_flags_horizontal = Control.SIZE_EXPAND_FILL; content.add_theme_constant_override("separation", 12); form_scroll.add_child(content)
	explanation = Label.new(); explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; explanation.text = "Choose a game type. We'll create its player, cameras, inventory, save support and a playable room. Everything remains editable."; content.add_child(explanation)
	title_input = LineEdit.new(); title_input.placeholder_text = "Game title"; title_input.text = "My Game"; _row(content, "Game title", title_input)
	genre = OptionButton.new()
	for value in PSXGameDefinition.TITLES: genre.add_item(value)
	_row(content, "Game type", genre)
	folder_input = LineEdit.new(); folder_input.text = "res://games/my_game"; _row(content, "New project folder", folder_input)
	title_input.text_changed.connect(func(value: String): folder_input.text = "res://games/" + value.to_snake_case().validate_filename().replace(" ", "_"))
	camera = OptionButton.new(); _row(content, "Camera", camera)
	formation_label = Label.new(); formation_label.text = "Battle presentation"; content.add_child(formation_label)
	formation = OptionButton.new(); content.add_child(formation)
	combat_row = HFlowContainer.new(); content.add_child(combat_row)
	for row in [["stomp", "Hop and bop"], ["melee", "Melee attack"], ["shooting", "Projectile attack"]]:
		var check := CheckBox.new(); check.text = row[1]; combat_row.add_child(check); attack[row[0]] = check
	capture = CheckBox.new(); capture.text = "Enable creature capture"; content.add_child(capture)
	inventory = CheckBox.new(); inventory.text = "Visual inventory menu"; content.add_child(inventory)
	examples = CheckBox.new(); examples.text = "Include the playable example adventure"; examples.clip_text = true; examples.tooltip_text = "Leave unchecked to start with a cleared base room."; content.add_child(examples)
	var note := Label.new(); note.text = "426 × 240 widescreen • editable controls • PlayerManager • inventory and save services\nYour existing scenes are kept. Creating a game sets its starting scene for F5."; note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; content.add_child(note)
	status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; content.add_child(status)
	genre.item_selected.connect(_defaults); confirmed.connect(_submit); _defaults(0)
func _row(parent: Node, caption: String, control: Control) -> void:
	var row := VBoxContainer.new(); parent.add_child(row)
	var label := Label.new(); label.text = caption; row.add_child(label); control.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(control)
	if control is OptionButton: control.fit_to_longest_item = false; control.clip_text = true
func _defaults(index: int) -> void:
	var key: String = PSXGameDefinition.GENRES[index]
	capture.visible = key == "roam_platformer"
	capture.button_pressed = true
	camera.clear()
	var cameras: Array = {
		"adventure": ["Top-down room camera"], "platformer": ["Side-scrolling follow camera"], "run_and_gun": ["Side-scrolling follow camera"], "metroidvania": ["Side-scrolling follow + connected room map"], "platformer_3d": ["Spline camera + movement rail"], "rpg_2d": ["Top-down room camera"], "rpg_3d": ["Scene spline + free 3D exploration"], "survival_horror": ["Fixed exploration / fixed combat", "Fixed exploration / shoulder combat"], "action_3d": ["Third-person follow / independent aim"], "fps": ["First-person mouse / right-stick look"], "shmup": ["Horizontal scrolling", "Vertical scrolling"], "brawler": ["Side view / belt-scrolling lanes"], "dungeon": ["First-person dungeon exploration"], "tactics": ["Isometric 3D tactical board"], "rail_shooter_2d": ["Light-gun / cover", "Rail flight / dodge"], "rail_shooter_3d": ["Light-gun / cover", "Rail flight / dodge"], "rhythm": ["Scrolling beat lanes"], "action_rpg": ["Fixed camera / free arena movement"], "vector_shmup": ["Side / overhead / chase flight"], "roam_platformer": ["Free movement / orbit camera"], "stealth_shooter": ["Shoulder camera / focus aim"]}[key]
	for value in cameras: camera.add_item(value)
	formation.clear()
	for value in ["Opposing sides", "Enemy front", "Visible foreground party"]: formation.add_item(value)
	if key == "rpg_3d": formation.add_item("Mobile arena")
	formation.visible = key in ["rpg_2d", "rpg_3d"]; formation_label.visible = formation.visible
	combat_row.visible = key in ["platformer", "run_and_gun", "metroidvania", "platformer_3d"]
	attack.stomp.button_pressed = key in ["platformer", "platformer_3d", "metroidvania"]
	attack.melee.button_pressed = key == "metroidvania"; attack.shooting.button_pressed = key in ["run_and_gun", "metroidvania"]
	inventory.button_pressed = key not in ["platformer", "run_and_gun", "shmup", "rail_shooter_2d", "rail_shooter_3d", "rhythm", "vector_shmup"]
	inventory.disabled = key in ["rpg_2d", "rpg_3d", "survival_horror", "action_3d", "action_rpg", "dungeon", "tactics", "rail_shooter_2d", "rail_shooter_3d", "rhythm", "vector_shmup"]
	status.text = "Player health, movement, jump height and starting items can be edited on PlayerManager after creation."
func _submit() -> void:
	if title_input.text.strip_edges().is_empty(): status.text = "Enter a game title."; return
	var options := {"camera": camera.selected, "formation": formation.selected, "inventory": inventory.button_pressed, "examples": examples.button_pressed}
	if capture.visible: options.capture = capture.button_pressed
	if combat_row.visible:
		for key in attack: options[key] = attack[key].button_pressed
	setup_requested.emit(title_input.text, PSXGameDefinition.GENRES[genre.selected], folder_input.text.strip_edges(), options)



