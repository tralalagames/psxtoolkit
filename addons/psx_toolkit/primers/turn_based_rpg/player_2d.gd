class_name PSXRPGPlayer2D
extends CharacterBody2D
signal message(text: String)
@export var profile: PSXRPGProfile
@export var party: PSXRPGParty
@export var inventory: PSXRPGInventory
@export var health: PSXAdventureHealth
@export var equipment: PSXAdventureEquipment
@export var input_source: PSXSideInput
@export var explorer: PSXRPGExplorer
var facing := Vector2.DOWN
var checkpoint := Vector2.ZERO
var release_required := false
func _ready() -> void: explorer.setup(self)
func _physics_process(delta: float) -> void:
	if not explorer.can_move(): velocity = Vector2.ZERO; return
	var input := Input.get_vector("pf_left", "pf_right", "pf_up", "pf_down")
	velocity = input * profile.walk_speed_2d * (profile.run_multiplier if Input.is_action_pressed("pf_run") else 1.0)
	if input.length_squared() > 0.01: facing = input
	move_and_slide()
	explorer.tick(delta)
func prepare_save_menu() -> void: velocity = Vector2.ZERO; release_required = true
func save_block_reason() -> String: return "Finish the battle first." if get_node("/root/PSX").rpg.busy else ""
func capture_player_save() -> Dictionary: return explorer.capture()
func restore_player_save(data: Dictionary) -> void: explorer.restore(data)
func validate_player_save(data: Dictionary) -> String: return PSXRPGParty.validate_state(data, profile)
func after_spawn() -> void: velocity = Vector2.ZERO
