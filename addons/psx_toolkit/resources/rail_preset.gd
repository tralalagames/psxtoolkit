@tool
class_name PSXRailPreset
extends Resource
@export var walk_speed := 4.0
@export var run_speed := 6.5
@export var acceleration := 26.0
@export var gravity := 22.0
@export var jump_speed := 8.6
@export var jump_cut := 0.45
@export var coyote_seconds := 0.1
@export var buffer_seconds := 0.12
@export var maximum_health := 4
@export var stomp := true
@export var melee := false
@export var shooting := false
@export var show_inventory := true
@export var camera_smoothing := 9.0
@export var camera_look_ahead := 0.8
@export var camera_target_height := 0.8
@export_range(0, 1) var camera_jump_follow := 0.15
@export var camera_fov := 48.0
@export var map_camera_size := 28.0
@export var fall_limit := -9.0
