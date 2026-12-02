class_name PSXRPGPlayer3D
extends CharacterBody3D
signal message(text: String)
@export var profile: PSXRPGProfile
@export var party: PSXRPGParty
@export var inventory: PSXRPGInventory
@export var health: PSXAdventureHealth
@export var equipment: PSXAdventureEquipment
@export var input_source: PSXSideInput
@export var explorer: PSXRPGExplorer
@export var visual: Node3D
var facing := Vector3.BACK
var checkpoint := Vector3.ZERO
var release_required := false
func _ready() -> void: explorer.setup(self)
func _physics_process(delta: float) -> void:
	if not explorer.can_move(): velocity = Vector3.ZERO; return
	var input := Input.get_vector("pf_left", "pf_right", "pf_up", "pf_down")
	var camera := get_viewport().get_camera_3d()
	var right := camera.global_basis.x
	var back := camera.global_basis.z
	right.y = 0
	back.y = 0
	var direction := (right.normalized() * input.x + back.normalized() * input.y).limit_length()
	var speed := profile.walk_speed_3d * (profile.run_multiplier if Input.is_action_pressed("pf_run") else 1.0)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = maxf(-20, velocity.y - 24 * delta)
	move_and_slide()
	if direction.length_squared() > 0.01:
		facing = direction
		visual.rotation.y = atan2(facing.x, facing.z)
	explorer.tick(delta)
func prepare_save_menu() -> void: velocity = Vector3.ZERO; release_required = true
func save_block_reason() -> String:
	if get_node("/root/PSX").rpg.busy: return "Finish the battle first."
	return "Stand on solid ground before saving." if not is_on_floor() else ""
func capture_player_save() -> Dictionary: return explorer.capture()
func restore_player_save(data: Dictionary) -> void: explorer.restore(data)
func validate_player_save(data: Dictionary) -> String: return PSXRPGParty.validate_state(data, profile)
func after_spawn() -> void:
	velocity = Vector3.ZERO
	var camera := get_parent().get_node_or_null("CameraRig")
	if camera is PSXRPGFieldCamera: camera.snap()
