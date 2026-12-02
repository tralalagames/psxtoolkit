@tool
class_name PSXRPGProfile
extends Resource
@export var run_multiplier := 1.5
@export var title := "Echoes of the Starwell"
@export var party: Array[PSXRPGCharacter] = []
@export var rules: PSXRPGRules
## Optional Node scene whose root extends PSXRPGBattle.
@export var battle_scene: PackedScene
@export var attack: PSXRPGSkill
@export var guard: PSXRPGSkill
@export var layout: PSXRPGBattleLayout
@export var transition: PSXTransition
@export var save_profile: PSXSaveProfile
@export var currency: PSXItem
@export var controls: PSXSideControls
@export var items: Array[PSXItem] = []
@export var quantities: Array[int] = []
@export var inventory_layout: PSXInventoryLayout
@export_file("*.tscn") var entry_scene := ""
@export var walk_speed_2d := 65.0
@export var walk_speed_3d := 4.0
func character(id: StringName) -> PSXRPGCharacter:
	for member in party:
		if member.id == id: return member
	return null
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if party.is_empty() or party.size() > 4: errors.append("Use one to four party members.")
	var ids := {}
	for member in party:
		if member == null or member.id == &"" or ids.has(member.id): errors.append("Party members need unique IDs.")
		else: ids[member.id] = true
	if rules == null or attack == null or guard == null or layout == null or transition == null or save_profile == null or currency == null or controls == null: errors.append("Assign the RPG rules, actions, view, transition, controls and save profile.")
	if items.size() != quantities.size(): errors.append("Starting items and quantities must match.")
	return errors
