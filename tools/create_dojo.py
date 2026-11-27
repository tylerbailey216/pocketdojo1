"""Rebuild the editable Blender stage and its lightweight Godot backdrop."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def material(name, color, emission=0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color, 1)
    bsdf.inputs['Roughness'].default_value = .72
    if emission:
        bsdf.inputs['Emission Color'].default_value = (*color, 1)
        bsdf.inputs['Emission Strength'].default_value = emission
    return mat

wood = material('Smoked cedar', (.16,.065,.055))
gold = material('Warm brass', (.65,.34,.12))
wall = material('Midnight indigo plaster', (.045,.065,.115))
mat = material('Teal tatami', (.055,.18,.20))
seam = material('Mat seams', (.025,.09,.12))
pink = material('Rose lantern', (1,.22,.34), 3)
cyan = material('Jade light', (.18,.9,.8), 2)
paper = material('Lantern paper', (1,.65,.30), 2)

def box(name, loc, scale, surface, bevel=.04):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj=bpy.context.object
    obj.name=name
    obj.dimensions=scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(surface)
    if bevel:
        mod=obj.modifiers.new('Soft edges','BEVEL'); mod.width=bevel; mod.segments=2
        obj.modifiers.new('Normals','WEIGHTED_NORMAL')
    return obj

box('Stage foundation',(0,0,-.25),(12,9,.4),wood)
for i in range(24):
    box('Cedar floor plank',(-5.75+i*.5,0,-.025),(.48,8.5,.08),wood,.015)
box('Raised practice platform',(0,.2,.12),(9,5.2,.24),wood)
box('Tatami surface',(0,.2,.27),(8.7,5,.06),mat)
for x in [-2.9,0,2.9]:
    box('Tatami stitch',(x,.2,.307),(.025,4.95,.012),seam,0)
for y in [-1.45,.2,1.85]:
    box('Tatami stitch',(0,y,.307),(8.6,.025,.012),seam,0)
for x in [-4.27,4.27]:
    box('Jade stage border',(x,.2,.32),(.035,4.85,.025),cyan,.01)
for y in [-2.21,2.61]:
    box('Brass stage border',(0,y,.32),(8.55,.035,.025),gold,.01)

box('Back wall',(0,4,2.6),(14,.25,6),wall)
for x in [-5,-3.8,3.8,5]:
    box('Cedar pillar',(x,3.72,2.35),(.22,.3,5),wood)
for z in [.3,3.9,4.8]:
    box('Cross beam',(0,3.67,z),(12,.34,.24),wood)

# A circular moon gate and concentric brass rim.
for radius, surface, depth in [(1.85,gold,3.78),(1.73,wood,3.71),(1.59,cyan,3.66)]:
    bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=radius, depth=.07,
        location=(0,depth,2.35), rotation=(math.pi/2,0,0))
    bpy.context.object.name='Moon gate'
    bpy.context.object.data.materials.append(surface)
for x in [-1.05,-.52,0,.52,1.05]:
    height=2*math.sqrt(1.52**2-x*x)
    box('Window lattice',(x,3.59,2.35),(.045,.08,height),wood,.008)
for z in [1.6,2.35,3.1]:
    width=2*math.sqrt(1.52**2-(z-2.35)**2)
    box('Window lattice',(0,3.57,z),(width,.08,.045),wood,.008)

for x in [-3,3]:
    box('Lantern suspension',(x,3.1,4.1),(.025,.025,1.15),gold,0)
    box('Lantern glow',(x,3.1,3.48),(.48,.45,.72),paper,.08)
    for z in [3.09,3.85]: box('Lantern cap',(x,3.1,z),(.62,.56,.08),wood)
    for dx in [-.26,.26]: box('Lantern frame',(x+dx,2.85,3.48),(.035,.035,.7),wood,.005)
    bpy.ops.object.light_add(type='POINT',location=(x,2.5,3.3))
    bpy.context.object.data.energy=80
    bpy.context.object.data.color=(1,.37,.14)
    bpy.context.object.data.shadow_soft_size=1

for x in [-5.1,5.1]:
    box('Banner',(x,3.48,2.45),(.7,.035,2),wood)
    box('Banner gold stripe',(x,3.43,2.45),(.06,.02,1.5),gold,0)
    for z in [1.9,2.45,3]: box('Banner motif',(x,3.40,z),(.35,.025,.08),gold,.01)

def area(loc, color, power, size):
    bpy.ops.object.light_add(type='AREA',location=loc)
    obj=bpy.context.object; obj.data.energy=power; obj.data.color=color; obj.data.shape='DISK'; obj.data.size=size
    obj.rotation_euler=(Vector((0,0,0))-obj.location).to_track_quat('-Z','Y').to_euler()
area((0,-3,7),(.55,.75,1),1200,8)
area((-5,0,3),(1,.20,.35),500,5)
area((5,2,5),(.2,1,.8),700,5)
bpy.ops.object.camera_add(location=(0,-11,7.2))
camera=bpy.context.object
camera.rotation_euler=(Vector((0,1.2,1.45))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type='ORTHO'; camera.data.ortho_scale=11.5
scene=bpy.context.scene; scene.camera=camera
scene.render.engine='CYCLES'; scene.cycles.samples=24
scene.cycles.use_denoising=True
scene.render.resolution_x=1100; scene.render.resolution_y=800; scene.render.resolution_percentage=100
scene.world.color=(.035,.035,.055)
scene.view_settings.view_transform='AgX'
scene.render.image_settings.file_format='PNG'
(root/'art'/'arena').mkdir(parents=True,exist_ok=True)
(root/'source_art').mkdir(exist_ok=True)
scene.render.filepath=str(root/'art'/'arena'/'moon_dojo.png')
bpy.ops.wm.save_as_mainfile(filepath=str(root/'source_art'/'moon_dojo.blend'), compress=True)
bpy.ops.render.render(write_still=True)
