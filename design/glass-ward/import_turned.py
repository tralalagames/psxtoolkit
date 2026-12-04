"""Run Blender in background with --python import_turned.py -- input.fbx output.glb."""
from pathlib import Path
import sys
import math
import bpy
import numpy as np
from mathutils import Matrix, Vector

source, output = map(Path, sys.argv[sys.argv.index("--") + 1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(source))
scene = bpy.context.scene
rig = next(o for o in scene.objects if o.type == "ARMATURE")
body = next(o for o in scene.objects if o.type == "MESH")
actions = {a.name.split("|")[-1]: a for a in bpy.data.actions}
rig.animation_data_clear()
ad = rig.animation_data_create()
for image in bpy.data.images:
    if not image.has_data:
        image.reload()
    assert image.size[0] > 0, image.filepath

# Trim the still tails and the sword-ready hold before the first sweeping strike.
clips = [
    ("stumbling walk animation", "Stumble", 1, 120),
    ("okay the same stumbling walk but with arms out to grab", "Reach", 1, 120),
    ("laying down on stomach and getting up to standing", "RiseProne", 30, 147),
    ("laying down on back and getting up to standing", "RiseSupine", 30, 137),
    ("slash", "Slash", 20, 80),
    ("hit_to_body_01", "HitBody", 1, 32),
    ("hit_to_body_02", "HitRibs", 1, 42),
    ("hit_to_head", "HitHead", 1, 45),
    ("being shot and falling to the ground dead", "Death", 1, 62),
]
coords = np.empty(len(body.data.vertices) * 3, dtype=np.float32)
depsgraph = bpy.context.evaluated_depsgraph_get()
ad.action = actions[clips[1][0]]
scene.frame_set(5)
open_hand = {b.name: b.rotation_quaternion.copy() for b in rig.pose.bones
             if any(digit in b.name for digit in ("Thumb", "Index", "Mid", "Ring", "Pinky"))}
wrist_pose = {s: rig.pose.bones[s + '_Hand'].rotation_quaternion.copy() for s in ('L', 'R')}

def aim_segment(bone, child, target, frame):
    origin = bone.head.copy()
    toward = (child.head - origin).rotation_difference(target - origin)
    loc, rot, scale = bone.matrix.decompose()
    bone.matrix = Matrix.LocRotScale(loc, toward @ rot, scale)
    bone.keyframe_insert(data_path="rotation_quaternion", frame=frame)
    bpy.context.view_layer.update()


def rake(frame):
    # Relative to each shoulder, in FBX metres. The trailing arm crosses its
    # own strike plane three frames later. Both elbows fold outward.
    marks = [(20, (.09, -.13, -.13)), (33, (.22, .03, .095)),
             (40, (.17, -.13, .105)), (48, (.07, -.32, -.015)),
             (56, (.03, -.20, -.19)), (72, (.09, -.10, -.18))]
    for side, sign, delay in [("R", -1, 0), ("L", 1, 3)]:
        t = min(72, max(20, frame - delay))
        for (a, p), (b, q) in zip(marks, marks[1:]):
            if t <= b:
                f = (t - a) / (b - a)
                offset = Vector(p).lerp(Vector(q), f*f*(3-2*f))
                break
        upper, fore, hand = (rig.pose.bones[side + "_" + n] for n in ("Upperarm", "Forearm", "Hand"))
        shoulder = upper.head.copy()
        l1, l2 = (fore.head - shoulder).length, (hand.head - fore.head).length
        offset.x *= sign
        # Keep the wrists apart even as the source torso twists into the strike.
        offset.x = sign * max(.10, (shoulder.x + offset.x) * sign) - shoulder.x
        axis = offset.normalized()
        distance = min(offset.length, l1+l2-.001)
        along = (l1*l1 - l2*l2 + distance*distance) / (2*distance)
        pole = Vector((sign, .28, -.38))
        bend = (pole - axis * pole.dot(axis)).normalized()
        elbow = shoulder + axis*along + bend*max(0, l1*l1-along*along)**.5
        aim_segment(upper, fore, elbow, frame)
        aim_segment(fore, hand, shoulder + axis*distance, frame)
        hand.rotation_quaternion = wrist_pose[side]
        hand.keyframe_insert(data_path="rotation_quaternion", frame=frame)


rig.rotation_mode = "XYZ"
for src, name, start, end in clips:
    rig.rotation_euler.x = 0
    action = actions[src]
    ad.action = action
    ad.action_slot = action.slots[0]
    curves = action.layers[0].strips[0].channelbag(action.slots[0]).fcurves
    if name == "Slash":
        for bone, rotation in open_hand.items():
            path = rig.pose.bones[bone].path_from_id("rotation_quaternion")
            for axis, value in enumerate(rotation):
                curve = curves.find(path, index=axis)
                if curve:
                    for key in curve.keyframe_points:
                        key.co.y = key.handle_left.y = key.handle_right.y = value
    # Keep the lowest skinned vertex on the pavement. These retargeted prone poses
    # extend well below the FBX ground plane. Mesh coordinates are in rig space.
    for frame in range(start, end + 1):
        scene.frame_set(frame)
        if name == 'Slash':
            rake(frame)
        body.evaluated_get(depsgraph).data.vertices.foreach_get("co", coords)
        pitch = 0.0
        if name in ("RiseProne", "RiseSupine", "Death"):
            # The retarget pitches the entire fallen body onto its face. Level
            # the long body axis as it comes to rest or lifts off the ground.
            bones = rig.pose.bones
            feet = (bones["L_Foot"].head + bones["R_Foot"].head) * .5
            span = feet - bones["Head"].head
            slope = math.atan2(span.z + .035, span.y)
            slope = (slope + math.pi/2) % math.pi - math.pi/2
            weight = ((frame - 27)/22 if name == "Death" else (90 - frame)/36)
            weight = max(0, min(1, weight))
            pitch = -max(-.55, min(.55, slope)) * weight*weight*(3-2*weight)
            rig.rotation_euler.x = pitch
            rig.keyframe_insert(data_path="rotation_euler", index=0, frame=frame)
        height = coords[2::3] * math.cos(pitch) + coords[1::3] * math.sin(pitch)
        rig.location.z = -float(height.min())
        rig.keyframe_insert(data_path="location", index=2, frame=frame)
    ad.action = None
    action.use_frame_range = True
    action.frame_start, action.frame_end = start, end
    track = ad.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 0, action)
    track.mute = True
rig.location.z = 0
rig.rotation_euler.x = 0
bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB",
                          export_animation_mode="NLA_TRACKS", export_force_sampling=True,
                          export_negative_frame="SLIDE", export_anim_slide_to_zero=True)
