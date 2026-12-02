class_name PSXArcadePlayer
extends CharacterBody2D
signal message(text: String)
@export var profile: PSXArcadeProfile
@export var inventory: PSXAdventureInventory
@export var health: PSXAdventureHealth
@export var equipment: PSXAdventureEquipment
@export var input_source: PSXSideInput
@export var combat: PSXAdventureModule
@export var visual: Node2D
var facing := Vector2.RIGHT
var dead := false
var release_required := false
var height := 0.0
var vertical_speed := 0.0
func _ready() -> void:
	add_to_group("psx_player"); health.maximum = profile.maximum_health
	for module in [health, inventory, equipment, input_source, combat]:
		if module != null: module.setup(self)
	health.depleted.connect(_die)
func _physics_process(delta: float) -> void:
	if dead or get_node("/root/PSX").player_locked:
		velocity = Vector2.ZERO; release_required = true; return
	if release_required:
		if Input.is_action_pressed("pf_attack") or (InputMap.has_action("pf_jump") and Input.is_action_pressed("pf_jump")) or Input.is_action_pressed("pf_ability"): return
		release_required = false
	health.tick(delta, {}); equipment.tick(delta, {})
	if combat != null: combat.tick(delta, {})
	step(delta)
	if Input.is_action_just_pressed("pf_item"): equipment.use()
	if Input.is_action_just_pressed("pf_interact") and get_parent().has_method("interact"): get_parent().interact()
	visual.position.y = -height; queue_redraw()
func step(_delta: float) -> void: pass
func receive_hit(amount: int, source: Node = null) -> bool:
	if dead or get_node("/root/PSX").player_locked: return false
	var armor := inventory.equipped(&"armor")
	if armor != null and armor.behavior is PSXAdventureArmor: amount = maxi(1, amount - armor.behavior.defense)
	return health.receive(amount, source)
func _die() -> void:
	dead = true; get_parent().get_node("HUD").defeat()
func prepare_save_menu() -> void:
	velocity = Vector2.ZERO; release_required = true
	if combat != null: combat.cancel_action()
func save_block_reason() -> String:
	if dead or health.current <= 0 or height > 0: return "Stand safely before saving."
	return "Finish the encounter before saving." if not get_parent().can_save() else ""
func capture_player_save() -> Dictionary:
	return {"position": [position.x, position.y], "facing": [facing.x, facing.y], "health": {"current": health.current, "maximum": health.maximum}}
func restore_player_save(data: Dictionary) -> void:
	position = Vector2(data.position[0], data.position[1]); facing = Vector2(data.facing[0], data.facing[1]); health.maximum = int(data.health.maximum); health.current = int(data.health.current); after_spawn()
func after_spawn() -> void:
	dead = false; height = 0; vertical_speed = 0; velocity = Vector2.ZERO; release_required = true
