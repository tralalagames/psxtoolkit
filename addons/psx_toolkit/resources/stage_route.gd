@tool
class_name PSXStageRoute
extends Resource
@export var from: StringName
@export var to: StringName
@export var required_flags: Array[StringName] = []
@export var required_item: StringName
@export var hidden_until_unlocked := false
