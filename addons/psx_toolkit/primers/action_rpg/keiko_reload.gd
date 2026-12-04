extends SkeletonModifier3D

# The base clip owns the hips and gait. Solve only the two arms after it plays.
const RELEASE := .20
const PICKUP := .46
const SEATED := .82
const LEFT_KNUCKLE := Basis(Vector3(-.049,.954,-.295), Vector3(-.119,.288,.950), Vector3(.992,.082,.099))
# Left middle knuckle contact on the outside of the modeled stock, in gun space.
const SUPPORT_CONTACT := Vector3(.021, -.018, -.004)
var phase := -1.0
var duration: float
var keiko: Node3D
var spare: Node3D
var dropped: Node3D
var old_start: Transform3D
var released := false
var left := PackedInt32Array()
var right := PackedInt32Array()
var hip: int
var left_hip: int
var fingers := PackedInt32Array()
var grip_fingers := PackedInt32Array()
var magazine_well: Marker3D
var rig_to_body: Transform3D

func _ready() -> void:
	var rig := get_skeleton()
	for part in ["Arm", "ForeArm", "Hand"]:
		left.append(rig.find_bone("mixamorig_Left" + part))
		right.append(rig.find_bone("mixamorig_Right" + part))
	left.append(rig.find_bone("mixamorig_LeftHandMiddle1"))
	right.append(keiko.grip_bone)
	for finger in ["Index", "Middle", "Ring", "Pinky"]:
		for joint in [1, 2, 3]:
			fingers.append(rig.find_bone("mixamorig_LeftHand%s%d" % [finger, joint]))
			if finger != "Index":
				grip_fingers.append(rig.find_bone("mixamorig_RightHand%s%d" % [finger, joint]))
	magazine_well = keiko.get_node("Sidearm/Recoil/MagazineWell")
	hip = rig.find_bone("mixamorig_Hips")
	left_hip = rig.find_bone("mixamorig_LeftUpLeg")
	spare = keiko.get_node("FreshMagazine")
	dropped = keiko.get_node("ReleasedMagazine")

func set_phase(value: float) -> void:
	phase = value
	if value <= 0 or value >= 1:
		released = false
		spare.hide()
		dropped.hide()
		if value >= 1: phase = -1

func body_pose(bone: int) -> Transform3D:
	var pose := rig_to_body * get_skeleton().get_bone_global_pose(bone)
	return pose.orthonormalized()

func set_orientation(bone: int, body_basis: Basis) -> void:
	var rig := get_skeleton()
	var pose := rig.get_bone_global_pose(bone)
	var scale_ := pose.basis.get_scale()
	pose.basis = (rig_to_body.basis.orthonormalized().inverse() * body_basis).scaled_local(scale_)
	rig.set_bone_global_pose(bone, pose)

func point_segment(bone: int, child: int, target: Vector3) -> void:
	var pose := body_pose(bone)
	var axis := (body_pose(child).origin - pose.origin).normalized()
	var direction := (target - pose.origin).normalized()
	set_orientation(bone, Basis(Quaternion(axis, direction)) * pose.basis)

func pose_arm(chain: PackedInt32Array, target: Transform3D, outward: float, weight: float) -> void:
	var hand := body_pose(chain[2])
	var knuckle := body_pose(chain[3])
	# Target the knuckle rather than the wrist so the prop meets the palm.
	var wrist := hand.interpolate_with(target * (hand.inverse() * knuckle).inverse(), weight)
	var shoulder := body_pose(chain[0]).origin
	var elbow := body_pose(chain[1]).origin
	var upper := shoulder.distance_to(elbow)
	var lower := elbow.distance_to(hand.origin)
	var reach := wrist.origin - shoulder
	var distance := clampf(reach.length(), absf(upper - lower) + .001, upper + lower - .001)
	var axis := reach.normalized()
	var along := (upper*upper - lower*lower + distance*distance) / (2 * distance)
	var natural_bend := (elbow - shoulder).slide(axis)
	var pole := natural_bend.normalized().lerp(Vector3(outward, -.75, -.45).normalized(), weight)
	var bend := pole.slide(axis).normalized() * sqrt(maxf(0, upper*upper - along*along))
	point_segment(chain[0], chain[1], shoulder + axis * along + bend)
	point_segment(chain[1], chain[2], shoulder + axis * distance)
	set_orientation(chain[2], wrist.basis)

func _process_modification_with_delta(_delta: float) -> void:
	if not keiko.get_node("Sidearm").visible: return
	rig_to_body = keiko.global_transform.affine_inverse() * get_skeleton().global_transform
	# Fold the lower fingers around the stock while the index follows the aim clip.
	var rig := get_skeleton()
	for i in grip_fingers.size():
		var bone := grip_fingers[i]
		var curl: float = [.20, .48, .30][i % 3]
		rig.set_bone_pose_rotation(bone, rig.get_bone_pose_rotation(bone) * Quaternion(Vector3.RIGHT, curl))
	var held: Transform3D = body_pose(right[3]) * keiko.grip_mount
	var support := held * Transform3D(LEFT_KNUCKLE.orthonormalized(), SUPPORT_CONTACT)
	pose_arm(left, support, 1, 1)
	if phase < 0:
		curl_support_fingers(1.0)
		return
	var hips := body_pose(hip).origin
	var pouch := body_pose(left_hip).origin + Vector3(.122, -.035, .042)
	var weight := smoothstep(0, .17, phase) * (1.0 - smoothstep(SEATED, 1, phase))
	var tilt := Basis.from_euler(Vector3(-.15, .10, -.34))
	var gun := Transform3D(tilt, hips + Vector3(-.045, .32, .31))
	pose_arm(right, gun * keiko.grip_mount.affine_inverse(), -1, weight)
	gun = body_pose(right[3]) * keiko.grip_mount
	var socket := gun * magazine_well.position
	var under_grip := socket - gun.basis.y * .105
	var draw := smoothstep(PICKUP, .57, phase)
	var carry := smoothstep(.54, .74, phase)
	var seat := smoothstep(.74, SEATED, phase)
	var hand_point := pouch.lerp(pouch + Vector3(.025, .105, .04), draw)
	hand_point = hand_point.lerp(under_grip, carry).lerp(socket, seat)
	var reach_pouch := smoothstep(.12, .39, phase)
	hand_point = (under_grip + Vector3(.045, -.015, 0)).lerp(hand_point, reach_pouch)
	var hand_tilt := Basis(Vector3.RIGHT, lerpf(1.05, .35, carry)) * LEFT_KNUCKLE
	pose_arm(left, Transform3D(hand_tilt, hand_point), 1, weight)

	# Close the support hand around the spare, then relax it as the grip takes it.
	var grasp := smoothstep(.39, PICKUP, phase) * (1.0 - smoothstep(.80, .91, phase))
	curl_support_fingers(1.0 - weight + grasp)

	if phase >= RELEASE and not released:
		old_start = keiko.global_transform * Transform3D(gun.basis, socket + gun.basis.y * .033)
		released = true
	if released and phase < SEATED:
		var t := (phase - RELEASE) * duration
		var drop_position := old_start.origin - old_start.basis.y * .60 * t + Vector3.DOWN * 4.9 * t * t
		dropped.visible = drop_position.y > keiko.global_position.y + .04
		if dropped.visible:
			dropped.global_transform = Transform3D(old_start.basis * Basis(Vector3.RIGHT, -t * 2.8), drop_position)
	else: dropped.hide()
	spare.visible = phase >= PICKUP and phase < SEATED
	if spare.visible:
		var palm := body_pose(left[3])
		var grip_offset := (palm.basis.y * .020 - palm.basis.z * .012) * (1.0 - seat)
		spare.transform = Transform3D(gun.basis, palm.origin + grip_offset + gun.basis.y * .035)

func curl_support_fingers(amount: float) -> void:
	var rig := get_skeleton()
	for i in fingers.size():
		var bone := fingers[i]
		var curl: float = [-.58, -.88, -.42][i % 3] * amount
		rig.set_bone_pose_rotation(bone, rig.get_bone_pose_rotation(bone) * Quaternion(Vector3.RIGHT, curl))
