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
# Orientation of the index knuckle in the supplied steady aim pose.
const GRIP_IN_AIM := Basis(Vector3(-.485,.870,.093), Vector3(.481,.176,.859), Vector3(.731,.461,-.504))
# Seat the stock inside the palm, measured from the index knuckle in gun space.
@onready var grip_mount := Transform3D(GRIP_IN_AIM.orthonormalized().inverse(), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(.011, .004, -.014))
const KICK_TIME := .13
@onready var reload_pose := preload("res://addons/psx_toolkit/primers/action_rpg/keiko_reload.gd").new()
var kick_left := 0.0
var defeated := false
var last_gait: StringName = &"Idle"

func _ready() -> void:
	for clip in animator.get_animation_list():
		var loop := clip in [&"Idle", &"Aim"] or GROUND_SPEED.has(clip)
		animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	animator.animation_finished.connect(_finished)
	animator.play(&"Idle")
	reload_pose.keiko = self
	skeleton.add_child(reload_pose)
	skeleton.skeleton_updated.connect(_place_sidearm)

func set_reload_phase(value: float, duration: float) -> void:
	reload_pose.duration = duration
	reload_pose.set_phase(value)

func _place_sidearm() -> void:
	if $Sidearm.visible:
		var hand := skeleton.global_transform * skeleton.get_bone_global_pose(grip_bone)
		$Sidearm.global_transform = hand.orthonormalized() * grip_mount

func fire_sidearm() -> void:
	if defeated: return
	if animator.current_animation in [&"Idle", &"Walk", &"Run", &"Ready"]:
		animator.play(&"Aim", 0)
		animator.advance(0)
	kick_left = KICK_TIME
	$Sidearm.show()
	_place_sidearm()
	$Sidearm/Recoil/Muzzle/Flash.show()

func _process(delta: float) -> void:
	if kick_left <= 0: return
	kick_left = maxf(0, kick_left - delta)
	var age := KICK_TIME - kick_left
	var amount := smoothstep(0, .025, age) * (1.0 - smoothstep(.025, KICK_TIME, age))
	$Sidearm/Recoil.rotation.x = -.13 * amount
	$Sidearm/Recoil.position.z = -.016 * amount
	$Sidearm/Recoil/Muzzle/Flash.visible = age < .067

func locomotion(local_velocity: Vector3, running: bool, firing: bool) -> void:
	if defeated: return
	if reload_pose.phase >= 0:
		running = false
		firing = true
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
	$Sidearm.visible = firing or kick_left > 0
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
	reload_pose.set_phase(-1)
	$Sidearm.hide()
	animator.speed_scale = 1.0
	animator.play(&"Defeat", .12)

func _finished(clip: StringName) -> void:
	if not defeated and clip in [&"Ready", &"Boxing"]:
		animator.play(last_gait, .14)
