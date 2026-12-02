"""Convert the supplied FBX for Final Broadcast. Run from the project root with Blender."""
from pathlib import Path
import math
import bpy
from mathutils import Matrix, Vector, Quaternion

root = Path.cwd()
source = Path(__file__).resolve().parent
art = root / "addons/psx_toolkit/primers/action_rpg/art"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(next((source/"source").glob("*.fbx"))))
scene = bpy.context.scene
original = next(o for o in scene.objects if o.type=="ARMATURE")
meshes = [o for o in scene.objects if o.type=="MESH"]
clips = {}
for a in bpy.data.actions:
    if not a.name.startswith("Armature|"): continue
    raw = a.name.split("|",1)[1]
    key = "AimWalk" if raw.startswith("a walk ") else "Ready" if raw.startswith("now based") else {"box_02":"Boxing","defeat_03":"Defeat","walk":"Walk","run":"Run"}[raw]
    clips[key] = a
original.parent.animation_data_clear()
original.animation_data_clear()
original.animation_data_create()
rig = original.copy()
rig.data = original.data.copy()
rig.name = "KeikoSkeleton"
rig.data.name = "Keiko Tripo skeleton"
scene.collection.objects.link(rig)
rig.animation_data_clear()
rig.animation_data_create()
# Retain the supplied skinning, UVs, material and both 4K maps.
for mesh in meshes:
    world = mesh.matrix_world.copy()
    mesh.parent = rig
    mesh.matrix_world = world
    for mod in mesh.modifiers:
        if mod.type=="ARMATURE": mod.object = rig
bpy.ops.object.select_all(action="DESELECT")
for m in meshes: m.select_set(True)
bpy.context.view_layer.objects.active=meshes[0]
bpy.ops.object.join()
body=bpy.context.object
body.name="Keiko"
for mat in body.data.materials:
    if not mat or not mat.use_nodes: continue
    bsdf=next(n for n in mat.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
    bsdf.inputs["Metallic"].default_value=0
    bsdf.inputs["Roughness"].default_value=.82
    for node in mat.node_tree.nodes:
        if node.type=="TEX_IMAGE" and node.image:
            node.image.name = "keiko-tripo-normal" if "normal" in node.image.name else "keiko-tripo-color"
# Only the lateral footwork is borrowed. Both arm poses and the forward gaits are from the FBX.
before=set(scene.objects)
bpy.ops.import_scene.gltf(filepath=str(art/"keiko-matsura.glb"))
previous=set(scene.objects)-before
old=next(o for o in previous if o.type=="ARMATURE")
old_actions={t.name:t.strips[0].action for t in old.animation_data.nla_tracks}
for t in old.animation_data.nla_tracks:t.mute=True
if "AimLeft" not in old_actions:
    old_actions.update({a.name:a for a in bpy.data.actions})
unit=1.76/.978
bones={b.name.split(":")[-1]:b for b in rig.pose.bones}
hips=bones["Hips"]
old_base=old.data.bones["DEF-spine"]
def animate(source_rig, action):
    ad=source_rig.animation_data
    ad.action=action
    ad.action_slot=action.slots[0]

def evaluate(action,source_frame):
    animate(original,clips[action])
    scene.frame_set(int(source_frame),subframe=source_frame%1)
    return {b.name.split(":")[-1]:b.matrix_basis.copy() for b in original.pose.bones}

def recenter(pose):
    # World-space XY translation must come from the CharacterBody controller.
    b=original.pose.bones[hips.name]
    offset=b.head-b.bone.head_local
    local=b.bone.matrix_local.to_3x3().inverted() @ Vector((offset.x,offset.y,0))
    pose["Hips"].translation -= local
    return pose

def rotation_on_target(bone, desired_world):
    parent=bone.parent
    rest=parent.bone.matrix_local.inverted() @ bone.bone.matrix_local
    return (parent.matrix.to_quaternion() @ rest.to_quaternion()).inverted() @ desired_world
def previous_legs(key,phase):
    action=old_actions[key]
    animate(old,action)
    frame=action.frame_range[0]+phase*(action.frame_range[1]-action.frame_range[0])
    scene.frame_set(int(frame),subframe=frame%1)
    quats={}
    for side,s in [("Left",".L"),("Right",".R")]:
        for new,previous_name in [("UpLeg","thigh"),("Leg","shin"),("Foot","foot"),("ToeBase","toe")]:
            ob=old.pose.bones["DEF-"+previous_name+s]
            old_basis=old.matrix_world.to_quaternion()
            diff=old_basis @ ob.matrix.to_quaternion() @ ob.bone.matrix_local.to_quaternion().inverted() @ old_basis.inverted()
            target=bones[side+new]
            quats[target.name]=diff @ target.bone.matrix_local.to_quaternion()
    delta=old.matrix_world.to_3x3() @ (old.pose.bones[old_base.name].head-old_base.head_local)
    return quats, delta/unit

# Bake onto the supplied skeleton with each gameplay action in its own NLA track.
length={k:round(a.frame_range[1]-a.frame_range[0]) for k,a in clips.items()}
jobs={**length,"Idle":48,"Aim":60,"AimBack":length["AimWalk"],"AimRun":length["Run"],"AimRunBack":length["Run"],"AimLeft":21,"AimRight":21,"AimRunLeft":18,"AimRunRight":18}
for key,count in jobs.items():
    baked=bpy.data.actions.new("Game "+key)
    rig.animation_data.action=baked
    last={}
    for i in range(count+1):
        phase=i/count
        rotations={}
        aim_spine=None
        if key in length:
            pose=recenter(evaluate(key,i+1))
        elif key=="Idle":
            pose={n:Matrix.Identity(4) for n in bones}
            breath=math.sin(math.tau*phase)
            # Bring the supplied A-pose into a relaxed, two-footed field stance.
            for side,sign in [("Left",1),("Right",-1)]:
                for suffix,axis,angle in [("Arm",(0,1,0),sign*.34),("ForeArm",(1,0,0),-.12)]:
                    n=side+suffix
                    rest=bones[n].bone.matrix_local.to_quaternion()
                    pose[n]=(rest.inverted() @ Quaternion(axis,angle) @ rest).to_matrix().to_4x4()
            pose["Spine1"] @= Quaternion((1,0,0),.012*breath).to_matrix().to_4x4()
            pose["Neck"] @= Quaternion((0,1,0),.016*breath).to_matrix().to_4x4()
        elif key=="AimBack":
            pose=recenter(evaluate("AimWalk",1+(1-phase)*length["AimWalk"]))
        else:
            ready_frame=42+math.sin(math.tau*phase)*9
            pose=recenter(evaluate("Ready",ready_frame))
            if key in ("AimRun","AimRunBack"):
                aim_spine=original.pose.bones[bones["Spine"].name].matrix.to_quaternion().copy()
                gait=recenter(evaluate("Run",1+(1-phase if key.endswith("Back") else phase)*length["Run"]))
                for n in bones:
                    if n=="Hips" or any(part in n for part in ("Leg","Foot","Toe")):pose[n]=gait[n]
            elif key.endswith(("Left","Right")):
                rotations,delta=previous_legs(key,phase)
                pose["Hips"].translation=bones["Hips"].bone.matrix_local.to_3x3().inverted() @ delta
        # Set all local transforms before converting the borrowed world leg rotations.
        for n,b in bones.items():
            b.rotation_mode="QUATERNION"
            b.matrix_basis=pose[n]
        if aim_spine is not None:
            bpy.context.view_layer.update()
            bones["Spine"].rotation_quaternion=rotation_on_target(bones["Spine"],aim_spine)
        if rotations:
            for tier in ["UpLeg","Leg","Foot","ToeBase"]:
                bpy.context.view_layer.update()
                for side in ["Left","Right"]:
                    b=bones[side+tier]
                    b.rotation_quaternion=rotation_on_target(b,rotations[b.name])
        for b in bones.values():
            if b.name in last:
                q=b.rotation_quaternion.copy();q.make_compatible(last[b.name]);b.rotation_quaternion=q
            last[b.name]=b.rotation_quaternion.copy()
            b.keyframe_insert(data_path="rotation_quaternion",frame=i+1,group=b.name)
            if b==hips: b.keyframe_insert(data_path="location",frame=i+1,group=b.name)
    rig.animation_data.action=None
    track=rig.animation_data.nla_tracks.new();track.name=key
    track.strips.new(key,1,baked);track.mute=True
    print("BAKED",key,count,flush=True)
# Remove temporary motion references from the editable source before export.
for o in previous: bpy.data.objects.remove(o,do_unlink=True)
bpy.data.objects.remove(original,do_unlink=True)
for bone in rig.pose.bones:
    bone.matrix_basis=Matrix.Identity(4)
scene.frame_set(1)
bpy.ops.object.select_all(action="DESELECT")
for o in [rig,body,rig.parent]: o.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(art/"keiko-tripo.glb"),export_format="GLB",use_selection=True,export_animation_mode="NLA_TRACKS",export_force_sampling=True,export_yup=True)
bpy.ops.file.pack_all()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(source/"Keiko Tripo.blend"),compress=True)
