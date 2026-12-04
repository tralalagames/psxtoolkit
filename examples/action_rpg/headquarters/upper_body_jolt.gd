extends SkeletonModifier3D

# Bend the chest in character space, over the evaluated gait or attack pose.
const DURATION := .15
var time_left := 0.0
var chest := -1
var fighter: Node3D

func _ready() -> void:
	chest = get_skeleton().find_bone("Spine01")

func _process_modification_with_delta(_delta: float) -> void:
	if time_left <= 0 or chest < 0: return
	var skeleton := get_skeleton()
	var age := DURATION - time_left
	var amount := smoothstep(0, .028, age) * (1.0 - smoothstep(.028, DURATION, age))
	var pose := skeleton.get_bone_global_pose(chest)
	var axis := skeleton.global_basis.inverse() * fighter.global_basis.x
	pose.basis = Basis(axis.normalized(), -deg_to_rad(8.0) * amount) * pose.basis
	skeleton.set_bone_global_pose(chest, pose)
