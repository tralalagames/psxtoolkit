@tool
class_name PSXPlayerSettings
extends Resource
@export var genre := "adventure"
@export_range(1, 999) var maximum_health := 8
@export_range(1, 999) var starting_health := 8
@export_range(0.1, 1000) var walk_speed := 70.0
@export_range(0.1, 1500) var run_speed := 118.0
@export_range(0, 300) var jump_height := 24.6
@export_range(0.1, 2000) var gravity := 370.0
@export var jump_enabled := true
@export var run_enabled := true
@export var tackle_enabled := true
@export var stomp := false
@export var melee := true
@export var shooting := false
@export_range(1, 96) var inventory_capacity := 8
@export_range(50, 110) var field_of_view := 80.0
@export_range(0.0001, 0.02, 0.0001) var mouse_sensitivity := 0.003
@export_range(0.1, 10, 0.1) var look_speed := 1.8
@export var invert_look_y := false
@export_range(1, 9) var starting_lives := 3
@export_range(0.1, 1, 0.05) var focus_speed_multiplier := 0.45
@export_range(1, 999) var maximum_mana := 30
@export_range(1, 999) var maximum_stamina := 100.0
@export var starting_items: Array[PSXItem] = []
@export var starting_quantities: Array[int] = []
@export var party: Array[PSXRPGCharacter] = []
@export var party_starting_health: Array[int] = []
@export var party_starting_mana: Array[int] = []
@export_range(20, 1000) var reticle_speed := 220.0
@export_range(-300, 300, 1) var rhythm_offset_ms := 0.0
@export_range(20, 400) var rhythm_note_speed := 90.0
func visible_fields() -> Array[String]:
	var fields: Array[String] = ["walk_speed", "run_speed", "starting_items", "starting_quantities"]
	if genre == "tactics": return ["party","party_starting_health","party_starting_mana","starting_items","starting_quantities"]
	if genre in ["rail_shooter_2d","rail_shooter_3d"]: return ["maximum_health","starting_health","reticle_speed","starting_items","starting_quantities"]
	if genre == "vector_shmup": return ["maximum_health", "starting_health", "starting_items", "starting_quantities"]
	if genre == "rhythm": return ["maximum_health","starting_health","rhythm_offset_ms","rhythm_note_speed","starting_items","starting_quantities"]
	if genre in ["rpg_2d", "rpg_3d"]: fields.append_array(["party", "party_starting_health", "party_starting_mana"]); return fields
	fields.append_array(["maximum_health", "starting_health"])
	if genre not in ["survival_horror", "action_rpg", "shmup"]: fields.append_array(["jump_height", "gravity"])
	if genre == "adventure": fields.append_array(["jump_enabled", "run_enabled", "tackle_enabled", "melee"])
	if genre in ["platformer", "run_and_gun", "metroidvania", "platformer_3d"]: fields.append_array(["stomp", "melee", "shooting"])
	if genre in ["survival_horror", "action_rpg", "roam_platformer", "stealth_shooter", "action_3d", "fps", "dungeon"]: fields.append("inventory_capacity")
	if genre in ["fps", "dungeon"]: fields.append_array(["field_of_view", "mouse_sensitivity", "look_speed", "invert_look_y"])
	if genre == "dungeon": fields.append_array(["maximum_mana", "maximum_stamina"])
	if genre == "shmup": fields.erase("run_speed"); fields.append_array(["starting_lives", "focus_speed_multiplier"])
	return fields
func validate() -> String:
	if maximum_health < 1 or starting_health < 1 or starting_health > maximum_health: return "Starting health must be between 1 and maximum health."
	if walk_speed <= 0 or run_speed <= 0 or gravity <= 0 or jump_height < 0: return "Movement values must be positive (jump height may be zero)."
	if starting_items.size() != starting_quantities.size(): return "Each starting item needs a quantity."
	var ids := {}
	for index in starting_items.size():
		var item := starting_items[index]
		if item == null or item.id == &"" or ids.has(item.id) or starting_quantities[index] < 1: return "Starting inventory needs unique items and positive quantities."
		ids[item.id] = true
	return ""


