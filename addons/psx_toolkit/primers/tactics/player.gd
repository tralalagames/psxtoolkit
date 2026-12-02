class_name PSXTacticsPlayer
extends PSXRPGPlayer3D
func _physics_process(_delta: float) -> void: pass
func save_block_reason() -> String:
	return "Save before or after the battle." if get_parent().started and not get_parent().finished else ""
func after_spawn() -> void: velocity = Vector3.ZERO
