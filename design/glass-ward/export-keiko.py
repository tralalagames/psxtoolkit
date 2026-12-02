"""Bake the saved Rigify Actions and export Keiko for the Godot example.
Run in a background Blender process with the source .blend open.
The runtime skeleton and baked actions exist only in the export process.
"""
from pathlib import Path
import bpy

design = Path(bpy.data.filepath).parent
runtime = design.parents[1] / "addons/psx_toolkit/primers/action_rpg/art"
rig = bpy.data.objects["Keiko | Rigify"]
body = next(obj for obj in rig.children if obj.type == 'MESH')
bones = rig.pose.bones
scene = bpy.context.scene
actions = [bpy.data.actions[name] for name in (
    'Idle','Walk','Run','Aim','AimWalk','AimBack','AimLeft','AimRight',
    'AimRun','AimRunBack','AimRunLeft','AimRunRight')]
# Bake evaluated Rigify deform matrices onto a clean runtime hierarchy.
source=bpy.data.armatures.new('Keiko deform skeleton')
game=bpy.data.objects.new('KeikoSkeleton',source);bpy.context.collection.objects.link(game)
bpy.context.view_layer.objects.active=game;game.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
names=[b.name for b in rig.data.bones if b.name.startswith('DEF-') and body.vertex_groups.get(b.name)]
def parent(n):
    short=n[4:]
    if '.' in short and short[-2:] in ('.L','.R'):
        typ,side=short.split('.')
        par={'thigh':'spine','shin':'thigh','foot':'shin','toe':'foot','shoulder':'spine.003','upper_arm':'spine.003','forearm':'upper_arm','hand':'forearm'}[typ]
        return 'DEF-'+par+(('.'+side) if par in ('thigh','shin','foot','upper_arm','forearm') else '')
    if short=='spine':return None
    i=int(short.split('.')[1])-1
    return 'DEF-'+('spine' if not i else 'spine.%03d'%i)
for n in names:
    orig=rig.data.bones[n];b=source.edit_bones.new(n);b.head=orig.head_local;b.tail=orig.tail_local;b.matrix=orig.matrix_local
for n in names:
    par=parent(n)
    if par:source.edit_bones[n].parent=source.edit_bones[par]
bpy.ops.object.mode_set(mode='OBJECT')
game.animation_data_create()
for act in actions:
    name = act.name
    length = int(act.frame_range[1] - act.frame_range[0])
    anim=bpy.data.actions.new('Bake_'+name)
    game.animation_data.action=anim;rig.animation_data.action=act
    last={}
    for f in range(1,length+2):
        scene.frame_set(f)
        for n in names:
            b=game.pose.bones[n];par=parent(n);world=bones[n].matrix.copy()
            relative=b.bone.matrix_local.inverted()@world if not par else (source.bones[par].matrix_local.inverted()@b.bone.matrix_local).inverted() @ bones[par].matrix.inverted() @ world
            pos,q,sc=relative.decompose()
            if n in last:q.make_compatible(last[n])
            last[n]=q.copy();b.location=pos;b.rotation_quaternion=q;b.scale=sc
            for prop in ('location','rotation_quaternion','scale'):b.keyframe_insert(data_path=prop,frame=f,group=n)
    game.animation_data.action=None
    track=game.animation_data.nla_tracks.new();track.name=name
    track.strips.new(name,1,anim);track.mute=True
body.parent=game;body.modifiers[0].object=game
bpy.ops.object.select_all(action='DESELECT');body.select_set(True);game.select_set(True);bpy.context.view_layer.objects.active=game
scene.frame_set(1)
bpy.ops.export_scene.gltf(filepath=str(runtime/'keiko-matsura.glb'),use_selection=True,export_yup=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_optimize_animation_size=True)
print("BAKED",len(names),"bones",len(actions),"actions")
