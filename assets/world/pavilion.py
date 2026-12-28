"""Run with blender -b --factory-startup -P assets/world/pavilion.py."""
import bpy
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
materials = {}
def box(x,y,z,w,d,h,color):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x,y,z))
    obj=bpy.context.object
    obj.scale=(w,d,h)
    if color not in materials:
        mat=bpy.data.materials.new(color)
        mat.diffuse_color=tuple((c/255)**2.2 for c in bytes.fromhex(color))+(1,)
        materials[color]=mat
    obj.data.materials.append(materials[color])
    return obj

wood='642f28'
tile='273047'
box(0,0,1.6,6,5,3,'f5ce91')
for z in [.2,.65,2.45,3]:
    box(0,0,z,6.25,5.25,.18,wood)
for x in [-3,-1,1,3]:
    for y in [-2.55,2.55]:
        box(x,y,1.6,.22,.25,3.2,wood)
for side in [-1,1]:
    box(side*3,0,1.6,.23,.28,3,wood)
    box(0,side*2.54,1.4,1.8,.1,2.4,'46232a')
    for i in range(-14,15):
        box(i*.2,side*2.56,1.55,.045,.08,1.75,wood)
    for z in [1.2,1.9]:
        box(0,side*2.58,z,6,.1,.06,wood)
    for x in [-2,2]:
        box(x,side*2.95,2.36,.45,.45,.72,'ff6b35')
        box(x,side*2.95,2.76,.55,.55,.1,wood)
for i in range(13):
    z=3+i*.16
    roof=box(0,0,z,8-i*.32,7-i*.5,.24,tile)
    for v in roof.data.vertices:
        v.co.z += abs(v.co.x)*.1
    for side in [-1,1]:
        box(side*(4-i*.16),0,z+.08,.14,7-i*.5,.19,'ab5430')
box(0,0,5.12,4.6,.45,.32,'c59651')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.join()
bpy.ops.export_scene.gltf(filepath=str(Path(__file__).with_suffix('.glb')),export_format='GLB')
