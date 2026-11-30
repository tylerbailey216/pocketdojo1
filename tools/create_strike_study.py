"""Blender 5.2: editable articulated Blue Guard motion study, shared sprite frames."""
import bpy
import math
from pathlib import Path
from mathutils import Vector, Matrix

ROOT = Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def mat(name, rgb, metallic=0):
    m=bpy.data.materials.new(name); m.diffuse_color=(*rgb,1); m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*rgb,1)
    bs.inputs['Roughness'].default_value=.42
    bs.inputs['Metallic'].default_value=metallic
    return m

skin=mat('Warm brown skin',(.39,.19,.085))
blue=mat('Cobalt blue armor',(.025,.20,.63),.3)
white=mat('Ivory trim',(.82,.91,1),.3)
hair=mat('Golden ponytail',(.95,.57,.08))
dark=mat('Dark brown hairline',(.095,.033,.012))
eyes=mat('Eyes',(.025,.045,.09))
iris=mat('Blue iris',(.05,.48,.95),.2)

# Explicit joint poses keep the rendered animation reproducible and editable.
# Arm, elbow and hand are authored separately; this is not a whole-image lunge.
keys={
 0: ((-.22,0,3.03),(.04,-.02,2.63),(.45,-.06,3.03),0),
 3: ((-.35,0,3.10),(-.58,-.03,3.65),(-.32,-.06,4.22),-.08),
 6: ((-.22,0,3.18),(-.48,-.02,3.82),(.05,-.06,4.38),-.03),
 8: ((.05,0,2.98),(.66,-.02,2.65),(1.22,-.06,2.15),.16),
 11: ((.12,0,2.92),(.72,-.02,2.43),(1.15,-.06,1.93),.21),
 15: ((-.22,0,3.03),(.04,-.02,2.63),(.45,-.06,3.03),0),
}

def joints(frame):
    lo=max(k for k in keys if k<=frame); hi=min(k for k in keys if k>=frame)
    t=0 if lo==hi else (frame-lo)/(hi-lo); t=t*t*(3-2*t)
    a,b=keys[lo],keys[hi]
    shoulder=Vector(a[0]).lerp(Vector(b[0]),t)
    elbow=Vector(a[1]).lerp(Vector(b[1]),t)
    hand=Vector(a[2]).lerp(Vector(b[2]),t)
    lean=a[3]*(1-t)+b[3]*t
    pelvis=Vector((-.18+lean,0,1.92))
    chest=Vector((-.15+lean,0,3.10))
    return {
      'torso':(pelvis,chest),
      'head':(chest+Vector((0,0,.10)),chest+Vector((0,0,.77))),
      'upper_arm':(shoulder+Vector((0,-.31,0)),elbow+Vector((0,-.31,0))),
      'forearm':(elbow+Vector((0,-.31,0)),hand+Vector((0,-.31,0))),
      'back_arm':(chest+Vector((0,.28,-.09)),Vector((.18,.28,2.58))),
      'back_forearm':(Vector((.18,.28,2.58)),Vector((.50,.28,2.98))),
      'front_thigh':(pelvis+Vector((.04,-.17,0)),Vector((.42,-.2,1.13))),
      'front_shin':(Vector((.42,-.2,1.13)),Vector((.63,-.2,.16))),
      'rear_thigh':(pelvis+Vector((-.05,.17,0)),Vector((-.68,.20,1.04))),
      'rear_shin':(Vector((-.68,.20,1.04)),Vector((-.88,.2,.16))),
    }

rest=joints(0)
bpy.ops.object.armature_add()
rig=bpy.context.object; rig.name='BlueGuard_Strike_Rig'
bpy.ops.object.mode_set(mode='EDIT')
rig.data.edit_bones.remove(rig.data.edit_bones[0])
for name,(start,end) in rest.items():
    bone=rig.data.edit_bones.new(name); bone.head=start; bone.tail=end
bpy.ops.object.mode_set(mode='OBJECT')
parts=[]

def bind(obj,bone,surface):
    obj.data.materials.append(surface)
    group=obj.vertex_groups.new(name=bone)
    group.add(list(range(len(obj.data.vertices))),1,'REPLACE')
    mod=obj.modifiers.new('Articulated motion','ARMATURE'); mod.object=rig
    for polygon in obj.data.polygons: polygon.use_smooth=True
    parts.append(obj)
    return obj

def oval(name,location,scale,surface,bone):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=location)
    obj=bpy.context.object; obj.name=name; obj.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return bind(obj,bone,surface)

def limb(name,bone,radius,surface):
    start,end=rest[bone]; delta=end-start
    bpy.ops.mesh.primitive_cone_add(vertices=16,radius1=radius*.8,radius2=radius,depth=delta.length,location=(start+end)*.5)
    obj=bpy.context.object; obj.name=name
    obj.rotation_euler=delta.to_track_quat('Z','Y').to_euler()
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    bind(obj,bone,surface)
    oval(name+' joint',end,(radius*.85,)*3,surface,bone)

# The study is deliberately a stylized 3D training model, not a claimed finished
# recreation of the illustrated production character.
oval('Torso',(-.15,0,2.72),(.35,.25,.63),blue,'torso')
oval('Waist',(-.18,0,2.10),(.26,.22,.32),skin,'torso')
oval('Hip armor',(-.18,0,1.95),(.34,.25,.24),blue,'torso')
oval('Belt trim',(-.18,0,2.12),(.31,.245,.075),white,'torso')
oval('Head',(-.12,-.015,3.58),(.36,.30,.43),skin,'head')
oval('Brown hair cap',(-.17,.025,3.82),(.36,.30,.24),dark,'head')
oval('Ponytail tie',(-.42,.08,3.94),(.13,.13,.12),blue,'head')
oval('Ponytail upper',(-.62,.10,3.60),(.22,.16,.52),hair,'head')
oval('Ponytail sweep',(-.78,.12,3.11),(.17,.15,.39),hair,'head')
oval('Face nose',(.21,-.18,3.56),(.12,.08,.08),skin,'head')
for x,y in [(.055,-.283),(.24,-.17)]:
    oval('Eye white',(x,y,3.67),(.11,.035,.12),white,'head')
    oval('Blue iris',(x+.025,y-.028,3.67),(.055,.018,.075),iris,'head')
    oval('Pupil',(x+.035,y-.042,3.67),(.025,.012,.05),eyes,'head')
for bone in ['upper_arm','back_arm']:
    limb('Upper arm',bone,.12,skin)
    start=rest[bone][0]
    oval('Shoulder armor',start,(.22,.24,.13),white,bone)
for bone in ['forearm','back_forearm']:
    limb('Cobalt gauntlet',bone,.14,blue)
    end=rest[bone][1]
    oval('Glove',end,(.16,.125,.16),blue,bone)
    oval('Wrist trim',end+Vector((0,0,-.12)),(.15,.13,.04),white,bone)
for bone in ['front_thigh','rear_thigh']: limb('Upper leg',bone,.20,skin)
for bone in ['front_shin','rear_shin']:
    limb('Armored boot',bone,.18,blue)
    start,end=rest[bone]
    oval('Boot rim',start,(.19,.19,.07),white,bone)
    oval('Boot toe',end+Vector((.12,-.025,-.02)),(.27,.18,.12),blue,bone)

for frame in range(16):
    pose=joints(frame)
    for name,(start,end) in pose.items():
        pb=rig.pose.bones[name]
        delta=end-start
        rotation=delta.to_track_quat('Y','Z')
        pb.matrix=Matrix.LocRotScale(start,rotation,Vector((1,delta.length/rig.data.bones[name].length,1)))
        pb.keyframe_insert('location',frame=frame)
        pb.keyframe_insert('rotation_quaternion',frame=frame)
        pb.keyframe_insert('scale',frame=frame)
rig['purpose']='Blue Guard tutorial motion study: ready, anticipation, overhead windup, downward palm strike, follow-through, recovery'
rig['impact_frame']=8

def area(location,color,power,size):
    bpy.ops.object.light_add(type='AREA',location=location)
    obj=bpy.context.object; obj.data.energy=power; obj.data.color=color; obj.data.size=size
    obj.rotation_euler=(Vector((0,0,2))-obj.location).to_track_quat('-Z','Y').to_euler()
area((1,-5,7),(.8,.9,1),700,5)
area((-3,2,5),(.25,.55,1),800,4)
area((4,2,3),(1,.65,.25),500,4)
bpy.ops.object.camera_add(location=(.4,-12,4.4))
cam=bpy.context.object
cam.rotation_euler=(Vector((.25,0,2.25))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=5.0
scene=bpy.context.scene; scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=8;scene.cycles.use_denoising=True
scene.render.resolution_x=384;scene.render.resolution_y=512;scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA'
scene.render.fps=20;scene.frame_start=0;scene.frame_end=15
scene.world.color=(.12,.12,.16)
out=ROOT/'art'/'training';out.mkdir(parents=True,exist_ok=True)
scene.render.filepath=str(out/'strike_')
scene.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'source_art'/'blue_guard_strike_study.blend'),compress=True)
bpy.ops.render.render(animation=True)
