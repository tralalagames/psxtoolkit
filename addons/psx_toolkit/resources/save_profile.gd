@tool
class_name PSXSaveProfile
extends Resource
## Give each game its own stable ID. Saves live outside the project in user://.
@export var game_id := "mossbound_shrine"
@export_range(1, 12) var slot_count := 3
@export var currency_id: StringName = &"coins"
@export var currency_title := "Coins"
@export var menu_title := "MEMORY SHRINE"

func validate() -> String:
	if game_id.is_empty() or game_id.length() > 64: return "Game ID must contain 1–64 letters, digits, underscores or hyphens."
	for character in game_id:
		if not character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-":
			return "Game ID may only contain letters, digits, underscores and hyphens."
	if slot_count < 1 or slot_count > 12: return "Choose between 1 and 12 save slots."
	return ""
