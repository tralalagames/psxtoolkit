extends SceneTree

const MODEL := preload("res://examples/action_rpg/survivor.tscn")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func run() -> void:
	var actor := MODEL.instantiate()
	root.add_child(actor)
	var anim: AnimationPlayer = actor.animator
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sk: Skeleton3D = actor.skeleton
	var pelvis := sk.find_bone("mixamorig_Hips")
	check(pelvis >= 0 and actor.grip_bone >= 0, "Tripo skin and hand attachment")
	for clip: StringName in [&"Idle", &"Ready", &"Aim", &"Boxing", &"Defeat"]:
		check(anim.has_animation(clip), "Missing pose " + clip)
	for clip: StringName in actor.GROUND_SPEED:
		check(anim.has_animation(clip), "Missing locomotion clip " + clip)
		if not anim.has_animation(clip): continue
		anim.play(clip,0)
		anim.advance(0)
		for side in ["Left","Right"]:
			inspect_leg(sk,anim,pelvis,sk.find_bone("mixamorig_"+side+"Foot"),clip)
	actor.locomotion(Vector3(4,0,0),true,true)
	check(anim.current_animation == &"AimRunLeft" and actor.get_node("Sidearm").visible,"Running aimed sidestep")
	actor.locomotion(Vector3.ZERO,false,false)
	check(anim.current_animation == &"Idle" and not actor.get_node("Sidearm").visible,"Relaxed unarmed idle")
	actor.locomotion(Vector3.ZERO,false,true)
	check(anim.current_animation == &"Ready","Draw uses supplied standing take")
	anim.advance(anim.current_animation_length + .1)
	check(anim.current_animation == &"Aim","Standing take settles to a held aim")
	actor.burst()
	check(anim.current_animation == &"Boxing","Burst uses supplied boxing motion")
	actor.fall()
	actor.locomotion(Vector3.ZERO,false,false)
	check(anim.current_animation == &"Defeat" and anim.get_animation("Defeat").loop_mode == Animation.LOOP_NONE,"Defeat plays once and overrides movement")
	print("Keiko locomotion failures: ", failures)
	quit(1 if failures else 0)

func inspect_leg(sk: Skeleton3D, anim: AnimationPlayer, pelvis: int, foot: int, clip: StringName) -> void:
	var rooted := true
	var lowest := INF
	var travel := 0.0
	var first := Vector3.ZERO
	for i in 80:
		anim.seek(i * anim.current_animation_length / 80.0,true)
		anim.advance(0)
		var hip := sk.to_global(sk.get_bone_global_pose(pelvis).origin)
		var ankle := sk.to_global(sk.get_bone_global_pose(foot).origin)
		rooted = rooted and Vector2(hip.x,hip.z).length() < .15
		lowest = minf(lowest, ankle.y)
		if i == 0: first = ankle
		travel = maxf(travel, first.distance_to(ankle))
	check(rooted, "%s drifts away from the controller" % clip)
	check(lowest > .045 and lowest < .22 and travel > .12, "%s foot has no grounded step" % clip)
