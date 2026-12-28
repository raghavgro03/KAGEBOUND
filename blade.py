import bpy,math
bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(name,color,metal):
 m=bpy.data.materials.new(name)
 m.diffuse_color=(*color,1)
 m.metallic=metal
 m.roughness=.24
 return m
gold=mat('Gilt',(.9,.46,.08),.6)
steel=mat('Stormsteel',(.46,.81,1),.45)
silk=mat('Indigo',(.02,.03,.09),0)
def disk(z,r,d,m):
 bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=r,depth=d,location=(0,0,z))
 bpy.context.object.data.materials.append(m)
disk(0,.025,.34,silk)
for i in range(9): disk(-.16+i*.04,.026,.006,gold)
disk(.17,.109,.023,gold)
v=[];f=[]
for i in range(33):
 t=i/32
 w=.034*(1-.27*t)*(.05 if i==32 else 1)
 for x,y in [(w,0),(0,.009),(-w,0),(0,-.009)]: v.append((x+.09*t*t,y,.18+1.18*t))
 if i:
  for j in range(4):
   a=4*i+j;b=4*i+(j+1)%4
   f.append((a-4,b-4,b,a))
mesh=bpy.data.meshes.new('Stormfang')
mesh.from_pydata(v,[],f)
mesh.materials.append(steel)
bpy.context.collection.objects.link(bpy.data.objects.new('Stormfang',mesh))
bpy.ops.export_scene.gltf(filepath=bpy.path.abspath(__file__).replace('blade.py','blade.glb'),export_format='GLB')
