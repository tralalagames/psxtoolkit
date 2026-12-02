class_name PSXSessionPlayer
extends Node
signal message(text: String)
@export var profile: PSXSessionProfile
@export var health: PSXAdventureHealth
@export var inventory: PSXAdventureInventory
@export var equipment: PSXAdventureEquipment
@export var input_source: PSXSideInput
var dead := false
func _ready() -> void:
	add_to_group("psx_player"); health.maximum = profile.maximum_health
	for component in [health,inventory,equipment,input_source]: component.setup(self)
	health.depleted.connect(func(): dead = true; get_parent().finish(false))
func _process(delta: float) -> void:
	if get_node("/root/PSX").player_locked: return
	health.tick(delta,{}); equipment.tick(delta,{})
func receive_hit(amount: int, source: Node = null) -> bool:
	if dead or get_node("/root/PSX").player_locked: return false
	return health.receive(amount,source)
func prepare_save_menu() -> void: pass
func save_block_reason() -> String:
	if dead or health.current <= 0: return "Cannot save a defeated run."
	return "Save at the stage checkpoint." if not get_parent().can_save() else ""
func capture_player_save() -> Dictionary:
	var dimension := 3 if is_class("Node3D") else 2
	return {"dimensions":dimension,"position":[0,0,0] if dimension == 3 else [0,0],"facing":[0,0,1] if dimension == 3 else [1,0],"health":{"current":health.current,"maximum":health.maximum}}
func restore_player_save(data: Dictionary) -> void:
	health.current = int(data.health.current); health.maximum = int(data.health.maximum); dead = false
func after_spawn() -> void: pass
func validate_player_save(data: Dictionary) -> String:
	var records = data.get("game_state",{}).get("sessions",{})
	if not records is Dictionary: return "Invalid stage records."
	for id in records:
		var record = records[id]
		if not record is Dictionary: return "Invalid stage record."
		for key in ["score","combo"]:
			var value = record.get(key,0)
			if not (value is float or value is int) or not is_finite(value) or value < 0 or value != floor(value): return "Invalid stage score."
	return ""

