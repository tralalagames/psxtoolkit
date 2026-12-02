@tool
class_name PSXHorrorCameraZone
extends Node3D
## Drag the Camera3D and adjust this local box in the inspector. Higher priority wins.
@export var extent := Vector3(12, 5, 12)
@export var priority := 0
@export var camera: Camera3D
func contains(point: Vector3, margin := 0.0) -> bool:
	var local := to_local(point)
	var half := extent * 0.5 + Vector3.ONE * margin
	return absf(local.x) <= half.x and absf(local.y) <= half.y and absf(local.z) <= half.z
