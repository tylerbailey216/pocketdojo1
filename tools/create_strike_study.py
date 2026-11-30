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

skin=mat('Warm brown skin',(.49,.255,.12))
blue=mat('Cobalt blue armor',(.018,.12,.42),.2)
white=mat('Ivory trim',(.88,.92,1),.15)
hair=mat('Golden ponytail',(.95,.57,.08))
dark=mat('Dark brown hairline',(.095,.033,.012))
eyes=mat('Eyes',(.025,.045,.09))
iris=mat('Blue iris',(.05,.48,.95),.2)
lip=mat('Warm face detail',(.17,.055,.025))
goldlight=mat('Gold strand highlight',(1,.73,.22))
seam=mat('Ink and costume lacing',(.012,.018,.032))
azure=mat('Armor highlight',(.045,.32,.75),.15)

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

def stroke(name,points,radius,surface,bone,radii=None):
    curve=bpy.data.curves.new(name,'CURVE');curve.dimensions='3D'
    curve.resolution_u=16;curve.bevel_depth=radius;curve.bevel_resolution=3
    spline=curve.splines.new('BEZIER');spline.bezier_points.add(len(points)-1)
    for index,(p,co) in enumerate(zip(spline.bezier_points,points)):
        p.co=co;p.handle_left_type='AUTO';p.handle_right_type='AUTO'
        if radii: p.radius=radii[index]
    obj=bpy.data.objects.new(name,curve);bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj;obj.select_set(True)
    bpy.ops.object.convert(target='MESH');obj=bpy.context.object
    bind(obj,bone,surface);obj.select_set(False)
    return obj

def plate(name,points,surface,bone,depth=.06):
    # A beveled, solid costume panel with its own editable geometry.
    verts=[(x,y,z) for x,y,z in points]+[(x,y+depth,z) for x,y,z in points]
    n=len(points);faces=[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]
    faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj)
    bevel=obj.modifiers.new('Soft armor edges','BEVEL');bevel.width=.025;bevel.segments=3
    bind(obj,bone,surface)
    return obj

# Reference-led costume pass. Still a 3D adaptation, not a traced illustration.
oval('Athletic abdomen',(-.18,0,2.32),(.255,.22,.43),skin,'torso')
oval('Cropped cobalt bodice',(-.15,0,2.79),(.36,.255,.35),blue,'torso')
oval('High collar',(-.15,0,3.12),(.18,.18,.14),blue,'torso')
stroke('Collar piping',[(-.32,-.14,3.17),(-.15,-.19,3.10),(.02,-.14,3.17)],.025,white,'torso')
stroke('Bodice lower piping',[(-.46,-.10,2.55),(-.20,-.24,2.49),(.15,-.12,2.57)],.028,white,'torso')
plate('Laced bodice inset',[(-.28,-.258,2.98),(-.04,-.258,2.98),(-.10,-.27,2.60),(-.23,-.27,2.60)],skin,'torso',.01)
for i in range(4):
    z=2.94-i*.083
    stroke('Crossed bodice lace',[(-.27,-.29,z),(-.07,-.29,z-.075)],.013,seam,'torso')
    stroke('Crossed bodice lace',[(-.07,-.29,z),(-.25,-.29,z-.075)],.013,seam,'torso')
oval('Hip armor',(-.18,0,1.95),(.34,.245,.28),blue,'torso')
stroke('V waist piping',[(-.49,-.13,2.12),(-.18,-.255,1.90),(.13,-.13,2.12)],.035,white,'torso')
oval('Navel',(-.17,-.222,2.30),(.018,.012,.035),lip,'torso')
for x in [-.33,-.08]:
    plate('Split blue tabard',[(x,.12,1.94),(x+.18,.12,1.94),(x+.17,.17,1.05),(x-.02,.17,1.20)],blue,'torso')
oval('Neck',(-.15,0,3.23),(.14,.14,.20),skin,'head')
oval('Head',(-.12,-.015,3.61),(.345,.285,.405),skin,'head')
oval('Ear',(-.43,-.04,3.56),(.08,.07,.12),skin,'head')
stroke('Ear fold',[(-.44,-.11,3.62),(-.47,-.12,3.56),(-.43,-.115,3.51)],.014,lip,'head')
oval('Brown hair cap',(-.17,.04,3.85),(.35,.285,.23),dark,'head')
stroke('Swept hairline',[(-.43,-.12,3.73),(-.34,-.23,3.88),(-.15,-.25,3.91),(.05,-.22,3.80),(.16,-.12,3.78)],.047,dark,'head')
for i in range(5):
    x=-.40+i*.105
    stroke('Swept brown hair grooves',[(x,-.04,4.02),(x+.02,-.20,3.97),(x+.07,-.255,3.85)],.012,lip,'head')
oval('Ponytail tie',(-.42,.12,4.00),(.14,.13,.12),blue,'head')
# A continuous swept ponytail, with tapered tip and longitudinal strands.
pony=[(-.44,.15,4.02),(-.70,.18,4.08),(-.87,.20,3.78),(-.91,.22,3.37),(-1.02,.24,2.97),(-1.14,.24,2.70),(-1.03,.24,2.52)]
pony_radii=[.65,1,1,.9,.7,.35,.015]
stroke('Gold ponytail main',pony,.18,hair,'head',pony_radii)
for offset in [-.10,0,.10]:
    stroke('Ponytail strand',[(x+offset*r,y-.17*r,z) for (x,y,z),r in zip(pony,pony_radii)],.018,goldlight,'head',pony_radii)
# Eyes sit against the face rather than protruding like the old study spheres.
for x in [-.25,.035]:
    oval('Eye ink surround',(x,-.269,3.65),(.104,.022,.123),seam,'head')
    oval('Almond eye',(x,-.286,3.65),(.088,.018,.104),white,'head')
    oval('Blue iris',(x+.025,-.306,3.65),(.044,.013,.078),iris,'head')
    oval('Pupil',(x+.035,-.319,3.65),(.022,.008,.060),eyes,'head')
    oval('Eye glint',(x+.021,-.328,3.686),(.014,.005,.021),white,'head')
    stroke('Focused brow',[(x-.09,-.285,3.83),(x-.02,-.303,3.845),(x+.075,-.28,3.81)],.021,dark,'head')
    stroke('Upper eyelash',[(x-.09,-.30,3.70),(x,-.313,3.76),(x+.08,-.30,3.70)],.014,seam,'head')
oval('Face nose',(.115,-.256,3.53),(.068,.055,.052),skin,'head')
stroke('Mouth',[(-.03,-.283,3.425),(.035,-.287,3.42),(.085,-.27,3.43)],.010,lip,'head')
for bone in ['upper_arm','back_arm']:
    limb('Upper arm',bone,.12,skin)
    start=rest[bone][0].copy()
    if bone=='back_arm': start.x=.12
    oval('Shoulder cobalt base',start,(.23,.25,.15),blue,'torso')
    # Three swept white fins per pauldron, matching the reference silhouette.
    for tier in range(3):
        z=start.z+.12-tier*.105
        x=start.x
        side=-1 if bone=='upper_arm' else 1
        y=start.y-.15
        plate('White swept shoulder fin',[(x-.16*side,y,z),(x+.13*side,y,z-.04),(x+.40*side,y+.06,z+.19),(x+.04*side,y+.04,z+.10)],white,'torso')
for bone in ['forearm','back_forearm']:
    limb('Cobalt gauntlet',bone,.14,blue)
    end=rest[bone][1]
    oval('Glove',end,(.16,.125,.16),blue,bone)
    oval('Wrist trim',end+Vector((0,0,-.12)),(.15,.13,.04),white,bone)
    start=rest[bone][0]
    stroke('Gauntlet white chevron',[tuple(start+Vector((-.07,-.14,-.02))),tuple((start+end)*.5+Vector((0,-.15,0))),tuple(end+Vector((-.06,-.14,0)))],.025,white,bone)
    for knuckle in range(3):
        oval('Glove knuckle',end+Vector((-.07+knuckle*.065,-.11,.04)),(.045,.035,.055),blue,bone)
for bone in ['front_thigh','rear_thigh']: limb('Upper leg',bone,.235,skin)
for bone in ['front_shin','rear_shin']:
    limb('Armored boot',bone,.18,blue)
    start,end=rest[bone]
    oval('Boot rim',start,(.19,.19,.07),white,bone)
    oval('Boot toe',end+Vector((.12,-.025,-.02)),(.27,.18,.12),blue,bone)
    oval('Boot knee shield',start+Vector((0,-.16,-.12)),(.15,.06,.23),blue,bone)
    stroke('Boot shield silver edge',[tuple(start+Vector((-.16,-.19,-.04))),tuple(start+Vector((0,-.22,.04))),tuple(start+Vector((.16,-.19,-.04)))],.028,white,bone)
    emblem=start+Vector((0,-.235,-.20))
    oval('Boot crest dot',emblem+Vector((0,0,.07)),(.041,.015,.041),white,bone)
    stroke('Boot crest left',[tuple(emblem),tuple(emblem+Vector((-.07,0,-.03))),tuple(emblem+Vector((-.045,0,-.12))),tuple(emblem+Vector((0,0,-.16)))],.022,white,bone)
    stroke('Boot crest right',[tuple(emblem),tuple(emblem+Vector((.07,0,-.03))),tuple(emblem+Vector((.045,0,-.12))),tuple(emblem+Vector((0,0,-.16)))],.022,white,bone)
    stroke('Boot shine',[tuple(start+Vector((.09,-.18,-.30))),tuple((start+end)*.5+Vector((.09,-.18,0)))],.025,azure,bone)

for frame in range(16):
    pose=joints(frame)
    for name,(start,end) in pose.items():
        pb=rig.pose.bones[name]
        delta=end-start
        # Preserve each rest bone's roll. A fresh track quaternion twisted the
        # costume around its bone and hid front-facing lacing/face details.
        rest_delta=rest[name][1]-rest[name][0]
        rotation=rest_delta.rotation_difference(delta) @ rig.data.bones[name].matrix_local.to_quaternion()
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
area((-3,-5,7),(1,.87,.72),600,5)
area((-3,2,5),(.40,.62,1),500,4)
area((4,-2,3),(.75,.85,1),160,4)
bpy.ops.object.camera_add(location=(.4,-12,4.4))
cam=bpy.context.object
cam.rotation_euler=(Vector((.25,0,2.25))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=5.0
scene=bpy.context.scene; scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=True
scene.view_settings.view_transform='Standard'
scene.render.use_freestyle=True
lines=scene.view_layers[0].freestyle_settings.linesets[0]
lines.select_crease=False;lines.select_material_boundary=False
lines.linestyle.color=(.015,.02,.035);lines.linestyle.thickness=1.1
scene.render.resolution_x=384;scene.render.resolution_y=512;scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA'
scene.render.fps=20;scene.frame_start=0;scene.frame_end=15
scene.world.color=(.12,.12,.16)
out=ROOT/'art'/'training';out.mkdir(parents=True,exist_ok=True)
scene.render.filepath=str(out/'strike_')
scene.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'source_art'/'blue_guard_strike_study.blend'),compress=True)
import sys
if '--preview' in sys.argv:
    scene.render.filepath=str(ROOT/'.cache'/'blue_guard_v2_preview.png')
    bpy.ops.render.render(write_still=True)
else:
    bpy.ops.render.render(animation=True)
