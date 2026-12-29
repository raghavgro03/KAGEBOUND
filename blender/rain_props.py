"""Rebuild both game-ready props with blender -b --factory-startup -P blender/rain_props.py"""
import bpy, math, os, random
from math import cos, sin, pi, tau
from mathutils import Vector

out=os.path.abspath("integration/rain")
random.seed(38)
def material(name, color, rough=.55, metal=0, glow=False):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs['Base Color'].default_value=(*color,1)
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    if glow:
        p.inputs['Emission Color'].default_value=(*color,1)
        p.inputs['Emission Strength'].default_value=3.4
    return m

dark=material('Lacquer',(.024,.018,.017),.28)
gold=material('Patinated brass',(.68,.34,.075),.31,.67)
silk=material('Vermilion',(.52,.025,.008))
stone=material('Basalt',(.085,.087,.094),.82)
paper=material('Washi',(1,.30,.045),glow=True)
rush=[material('Rush'+str(i),(.31*k,.155*k,.052*k)) for i,k in enumerate([.62,.87,1,.72])]
def reset():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    global vertices,faces,paints
    vertices,faces,paints=[],[],[]
def face(indices,m):
    faces.append(indices)
    paints.append(m)
def lathe(profile,m,n=64,axis=None,offset=(0,0,0)):
    # Radius and height pairs, bottom to top.
    start=len(vertices)
    for r,h in profile:
        for i in range(n):
            a=(i+.5)*tau/n
            v=Vector((r*cos(a),r*sin(a),h))
            vertices.append((axis@v if axis else v)+Vector(offset))
    for j in range(len(profile)-1):
        for i in range(n):
            a=start+j*n+i
            b=start+j*n+(i+1)%n
            face([a,b,b+n,a+n],random.choice(m) if isinstance(m,list) else m)
def bar(a,b,r,m,n=6):
    d=Vector(b)-Vector(a)
    lathe([(r,0),(r,d.length)],m,n,d.to_track_quat('Z','Y'),a)
def export(name):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    mats=list(dict.fromkeys(paints))
    for m in mats: mesh.materials.append(m)
    for poly,m in zip(mesh.polygons,paints): poly.material_index=mats.index(m)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out,name+".glb"),export_format='GLB',export_yup=True)
reset()
# The underside is closed to keep the rim visible during dodges.
lathe([(.001,.41),(.128,.39),(.447,.158),(.45,.172)],dark,96)
lathe([(.45,.172),(.129,.406),(.056,.435),(.001,.439)],rush,192)
for j in range(1,12):
    r=.45-j*.026
    h=.172+(.45-r)*.73
    lathe([(r+.004,h),(r,h+.005),(r-.002,h+.002)],dark if j in [1,2,10] else rush[0],80)
for i in range(32):
    c,s=cos(i*tau/32),sin(i*tau/32)
    bar((.45*c,.45*s,.173),(.127*c,.127*s,.409),.0024,gold if i%4==0 else dark,4)
lathe([(.445,.156),(.455,.159),(.456,.174),(.445,.181)],dark,96)
lathe([(.456,.166),(.457,.17),(.453,.174)],gold,96)
lathe([(.135,.402),(.126,.415),(.097,.427)],silk)
lathe([(.103,.424),(.069,.448),(.02,.45),(.001,.456)],gold)
for i in [-1,1]:
    bar((.145*i,0,.29),(.085*i,-.055,-.025),.006,silk)
export("RainKasa")
reset()
lathe([(.42,0),(.42,.14),(.32,.21),(.32,.25),(.21,.3)],stone,8)
lathe([(.175,.23),(.116,1.24),(.37,1.39),(.37,1.48)],dark,8)
for r,h in [(.18,.33),(.13,1.19),(.38,1.42),(.37,2.14)]:
    lathe([(r,h),(r,h+.033)],gold,8)
lathe([(.324,1.48),(.324,2.13)],paper,4)
for s in [-1,1]:
    for t in [-1,1]:
        bar((.23*s,.23*t,1.45),(.23*s,.23*t,2.18),.033,dark,4)
    for h in [1.56,1.6,2,2.04]:
        lathe([(.34,h),(.34,h+.013)],dark,4)
    for t in [-1,1]:
        for u in [-1,1]:
            bar((0,.237*s,1.8+t*.16),(.112*u,.237*s,1.8),.013,dark)
            bar((.237*s,0,1.8+t*.16),(.237*s,.112*u,1.8),.013,dark)
lathe([(.002,2.1),(.42,2.11),(.62,2.17),(.62,2.212),(.42,2.205),(.26,2.25),(.11,2.38),(.002,2.4)],dark,4)
lathe([(.622,2.18),(.622,2.198)],gold,4)
lathe([(.09,2.35),(.075,2.42),(.105,2.48),(.01,2.62)],gold,8)
export("Waylight")
