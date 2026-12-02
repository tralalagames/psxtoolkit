extends Node3D
## The visual rig faces local +Z, as expected by the free-movement controller.
@onready var right_arm: Node3D = $Jacket/RightArm
@onready var left_arm: Node3D = $Jacket/LeftArm
@onready var right_forearm: Node3D = $Jacket/RightArm/RightForearm
@onready var left_forearm: Node3D = $Jacket/LeftArm/LeftForearm
@onready var right_leg: Node3D = $RightThigh
@onready var left_leg: Node3D = $LeftThigh
var aim_weight := 0.0

func pose(phase: float, walking: bool, firing: bool, delta: float) -> void:
	aim_weight = move_toward(aim_weight,1.0 if firing else 0.0,delta*11)
	var swing := sin(phase)*0.46 if walking else 0.0
	right_leg.rotation.x = swing
	left_leg.rotation.x = -swing
	$RightThigh/RightShin.rotation.x = maxf(0,-swing)*0.75
	$LeftThigh/LeftShin.rotation.x = maxf(0,swing)*0.75
	right_arm.rotation = Vector3(lerpf(-swing*0.65,-1.48,aim_weight),0,0.39)
	left_arm.rotation = Vector3(swing*0.65,0,-0.39)
	right_forearm.rotation.x = -0.16
	left_forearm.rotation.x = -0.22
