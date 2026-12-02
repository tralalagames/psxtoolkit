@tool
extends "res://addons/psx_toolkit/editor/setup_wizard.gd"
const UI = preload("res://addons/psx_toolkit/editor/ui.gd")
const FEATURES := [
	"Top-down exploration\nSword & charged attacks\nItems, equipment & puzzles",
	"Hop-and-bop combat\nStage map & checkpoints\nJump, run & collectibles",
	"Directional shooting\nWeapons & power-ups\nStage map & checkpoints",
	"Connected room map\nAbility-gated exploration\nMelee & projectile combat",
	"Spline movement & camera\nFree-roam world map\nJump, stomp & collect",
	"Three battle perspectives\nParty, magic & leveling\nTop-down exploration",
	"Moving battle cameras\nSpline exploration camera\nParty, magic & leveling",
	"Fixed exploration cameras\nStationary or shoulder aiming\nLimited inventory & saves",
	"Independent movement & aim\nThird-person follow camera\nCombat, items & puzzles",
	"First-person movement & aiming\nWeapons, ammo & reloads\nDoors, pickups & saves",
	"Scrolling stages & waves\nShips & power-ups\nBosses & score results",
	"Belt movement & combos\nEnemy waves & bosses\nPickups & stage progression",
	"First-person dungeon exploration\nMelee, magic & stamina\nItems, puzzles & saves",
	"Grid movement & elevation\nParty, jobs & turn order\nSkills, equipment & leveling",
	"Targets, cover & reloads\nRail flight option\nCombos, civilians & bosses",
	"Spline camera & target waves\nLight-gun or flight controls\nBosses, combos & scores",
	"Visual beat-chart editor\nTap & hold notes\nTiming, calibration & results",
	"Fixed-camera exploration\nRun-and-fire arena combat\nCharge, pause & issue commands",
	"Continuous 3D camera changes\nEscort waves & repair gates\nShielded flagship pursuit",
	"Free camera & analog movement\nDouble jumps, glides & collectibles\nMoving platforms & optional capture",
	"Shoulder aiming & pulse combat\nPatrol routes & sight cones\nCrouch, recover a reel & extract"
]
var pages: TabContainer
var cards: GridContainer
var card_buttons: Array[Button] = []
var details: VBoxContainer
var review: VBoxContainer
var steps: Label
var back: Button
var current_step := 0
var filter := "All"
var card_scroll: ScrollContainer

func _ready() -> void:
	theme = UI.make_theme()
	super._ready()
	title = "PSX Toolkit · Create a game"
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 14 * UI.scale()); add_child(root)
	steps = UI.label(root, "", 13, UI.ACCENT); steps.clip_text = true
	pages = TabContainer.new(); pages.tabs_visible = false; pages.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(pages)
	var choice := VBoxContainer.new(); pages.add_child(choice)
	var row := UI.toolbar(choice); UI.heading(row, "What do you want to make?").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for caption in ["All", "2D", "3D"]:
		UI.button(row, caption, "grid", func(): filter = caption; _filter_cards())
	var body := HBoxContainer.new(); body.size_flags_vertical = Control.SIZE_EXPAND_FILL; choice.add_child(body)
	card_scroll = ScrollContainer.new(); card_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL; card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; body.add_child(card_scroll)
	cards = GridContainer.new(); cards.columns = 3; cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cards.add_theme_constant_override("h_separation", 12 * UI.scale()); cards.add_theme_constant_override("v_separation", 12 * UI.scale()); card_scroll.add_child(cards)
	for index in PSXGameDefinition.GENRES.size():
		var card := Button.new(); card.custom_minimum_size = Vector2(150, 166) * UI.scale(); card.size_flags_horizontal = Control.SIZE_EXPAND_FILL; card.toggle_mode = true; card.tooltip_text = PSXGameDefinition.TITLES[index] + "\n" + FEATURES[index]
		card.pressed.connect(func(): genre.select(index); _defaults(index)); cards.add_child(card); card_buttons.append(card)
		var margin := MarginContainer.new(); card.add_child(margin); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for edge in ["left", "top", "right", "bottom"]: margin.add_theme_constant_override("margin_" + edge, 6 * UI.scale())
		var content := VBoxContainer.new(); margin.add_child(content)
		UI.picture(content, index, 98)
		UI.label(content, PSXGameDefinition.TITLES[index], 12, UI.TEXT, true)
		UI.label(content, "3D" if _is_3d(index) else "2D", 10, UI.MUTED)
		_ignore_mouse(margin)
	var side := PanelContainer.new(); side.custom_minimum_size.x = 220 * UI.scale(); body.add_child(side)
	var detail_scroll := ScrollContainer.new(); detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; side.add_child(detail_scroll)
	details = VBoxContainer.new(); details.size_flags_horizontal = Control.SIZE_EXPAND_FILL; detail_scroll.add_child(details)
	form_scroll.reparent(pages)
	genre.get_parent().hide()
	explanation.text = "Make the foundation yours. Defaults can be changed later in the toolkit or Godot Inspector."
	var review_scroll := ScrollContainer.new(); review_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; pages.add_child(review_scroll)
	review = VBoxContainer.new(); review.size_flags_horizontal = Control.SIZE_EXPAND_FILL; review_scroll.add_child(review)
	confirmed.disconnect(_submit); confirmed.connect(_advance)
	back = add_button("Back", true, "back"); custom_action.connect(func(action): if action == "back": current_step = maxi(0, current_step - 1); _show_step())
	about_to_popup.connect(func(): current_step = 0; _show_step(); _responsive_cards.call_deferred())
	size_changed.connect(_responsive_cards)
	visibility_changed.connect(func():
		if not visible:
			cards.columns = 2
			details.get_parent().get_parent().hide()
	)
	_defaults(genre.selected); _show_step()

func _ignore_mouse(node: Node) -> void:
	if node is Control: node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children(): _ignore_mouse(child)

func _is_3d(index: int) -> bool:
	return PSXGameDefinition.GENRES[index] in ["platformer_3d", "rpg_3d", "survival_horror", "action_3d", "fps", "dungeon", "tactics", "rail_shooter_3d", "action_rpg", "vector_shmup", "roam_platformer", "stealth_shooter"]

func _responsive_cards() -> void:
	if cards == null: return
	details.get_parent().get_parent().visible = size.x >= 840 * UI.scale()
	cards.columns = 3 if size.x >= 980 * UI.scale() else 2 if size.x >= 420 * UI.scale() else 1

func _filter_cards() -> void:
	for i in card_buttons.size(): card_buttons[i].visible = filter == "All" or (_is_3d(i) and filter == "3D") or (not _is_3d(i) and filter == "2D")

func _defaults(index: int) -> void:
	super._defaults(index)
	if details == null: return
	for i in card_buttons.size(): card_buttons[i].set_pressed_no_signal(index == i)
	UI.clear(details); UI.picture(details, index, 125)
	UI.label(details, PSXGameDefinition.TITLES[index], 17, UI.TEXT, true)
	UI.label(details, FEATURES[index], 12, UI.MUTED, true)
	UI.label(details, "Customizable controls & shared save system", 12, UI.ACCENT, true)
	UI.label(details, "A starting point you can change. Art, cameras and gameplay systems remain yours.\n\nGenre artwork is illustrative, not included game content.", 11, UI.MUTED, true)

func _show_step() -> void:
	pages.current_tab = current_step
	steps.text = ["① Choose a primer     ② Make it yours     ③ Review & create", "✓ Choose a primer     ② Make it yours     ③ Review & create", "✓ Choose a primer     ✓ Make it yours     ③ Review & create"][current_step]
	back.visible = current_step > 0
	get_ok_button().text = "Create game" if current_step == 2 else "Continue →"
	if current_step == 2:
		UI.clear(review)
		UI.heading(review, "Ready to build " + title_input.text + ".")
		UI.label(review, PSXGameDefinition.TITLES[genre.selected], 14, UI.ACCENT)
		UI.picture(review, genre.selected, 150)
		for line in ["Starting room · player spawn, camera and collision", "PlayerManager · editable health, movement and loadout", "Controls · keyboard and controller bindings", "Save system · inventory, equipment, story flags and room", "Visual inventory · " + ("enabled" if inventory.button_pressed else "disabled"), "Example content · " + ("included" if examples.button_pressed else "cleared base room"), "Folder · " + folder_input.text]:
			UI.label(review, "✓  " + line, 12, UI.TEXT, true)
		UI.label(review, "Creates new scenes and resources, and sets the starting scene for F5. Existing scenes are kept.", 12, UI.MUTED, true)

func _advance() -> void:
	if current_step == 0: current_step = 1; _show_step(); return
	if title_input.text.strip_edges().is_empty(): status.text = "Enter a game title."; current_step = 1; _show_step(); title_input.grab_focus(); return
	if not folder_input.text.begins_with("res://") or folder_input.text.trim_prefix("res://").strip_edges().is_empty(): status.text = "Choose a new folder inside res://."; current_step = 1; _show_step(); folder_input.grab_focus(); return
	if current_step == 1: current_step = 2; _show_step(); return
	_submit()
