@tool
class_name PSXRoamProfile
extends PSXAction3DProfile

@export_group("Sound")
@export var jump_sound: AudioStream
@export var chime_sound: AudioStream

@export_group("Traversal")
@export var double_jump := true
@export var glide := true
@export_range(0.5, 10) var glide_fall_speed := 2.1
@export_range(0, 0.3, 0.01) var ledge_grace_seconds := 0.12
@export_group("Field actions")
@export var spin_enabled := true
@export var capture_enabled := true
@export_range(0.5, 5) var tool_reach := 2.2
