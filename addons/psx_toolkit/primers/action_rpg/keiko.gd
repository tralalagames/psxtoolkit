extends Node3D

# Approximate planted-foot travel in metres/second at each clip’s native rate.
const GROUND_SPEED := {
	&"Walk": 1.12, &"Run": 2.95, &"AimWalk": .87, &"AimBack": .89,
	&"AimLeft": 1.12, &"AimRight": 1.12, &"AimRun": 2.95, &"AimRunBack": 2.90,
	&"AimRunLeft": 2.42, &"AimRunRight": 2.34
}
@onready var animator := find_child("AnimationPlayer", true, false) as AnimationPlayer
@onready var skeleton: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]
@onready var grip_bone := skeleton.find_bone("mixamorig_RightHandIndex1")
var defeated := false
var last_gait: StringName = &"Idle"

func _ready() -> void:
	for clip in animator.get_animation_list():
		var loop := clip in [&"Idle", &"Aim"] or GROUND_SPEED.has(clip)
		animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	animator.animation_finished.connect(_finished)
	animator.play(&"Idle")
	skeleton.skeleton_updated.connect(_place_sidearm)

func _place_sidearm() -> void:
	if $Sidearm.visible:
		$Sidearm.position = to_local(skeleton.to_global(skeleton.get_bone_global_pose(grip_bone).origin))

func locomotion(local_velocity: Vector3, running: bool, firing: bool) -> void:
	if defeated: return
	var speed := Vector2(local_velocity.x, local_velocity.z).length()
	var next: StringName = &"Aim" if firing else &"Idle"
	if speed > 0.12:
		if not firing:
			next = &"Run" if running else &"Walk"
		elif absf(local_velocity.x) > absf(local_velocity.z):
			if running: next = &"AimRunLeft" if local_velocity.x > 0 else &"AimRunRight"
			else: next = &"AimLeft" if local_velocity.x > 0 else &"AimRight"
		else:
			if running: next = &"AimRun" if local_velocity.z >= 0 else &"AimRunBack"
			else: next = &"AimWalk" if local_velocity.z >= 0 else &"AimBack"
	last_gait = next
	if animator.current_animation == &"Boxing" and speed < .12 and not firing: return
	$Sidearm.visible = firing
	if next == &"Aim" and animator.current_animation in [&"Ready", &"Aim"]:
		return
	if animator.current_animation != next:
		var previous := animator.current_animation
		var phase := 0.0
		var keep_step := GROUND_SPEED.has(previous) and GROUND_SPEED.has(next)
		if keep_step:
			phase = animator.current_animation_position / animator.current_animation_length
		if next == &"Aim" and previous == &"Idle": next = &"Ready"
		animator.play(next, 0.14)
		if keep_step: animator.seek(phase * animator.get_animation(next).length)
	animator.speed_scale = clampf(speed / float(GROUND_SPEED[next]), 0.4, 3.3) if GROUND_SPEED.has(next) else 1.0

func burst() -> void:
	if defeated: return
	$Sidearm.hide()
	animator.speed_scale = 1.0
	animator.play(&"Boxing", .12)

func fall() -> void:
	defeated = true
	$Sidearm.hide()
	animator.speed_scale = 1.0
	animator.play(&"Defeat", .12)

func _finished(clip: StringName) -> void:
	if not defeated and clip in [&"Ready", &"Boxing"]:
		animator.play(last_gait, .14)
