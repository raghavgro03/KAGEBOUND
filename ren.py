import bpy,math,random,os
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(2)
navy='1a2542';gold='ef9b20';hair='121226';ink='0d1424';cream='deb98c'
mats={}
def finish(o,c):
 if c not in mats:
  m=bpy.data.materials.new(c)
  m.diffuse_color=tuple((int(c[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
  mats[c]=m
 o.data.materials.append(mats[c])
def oval(x,y,z,w,d,h,c):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=14,ring_count=9,location=(x,y,z))
 o=bpy.context.object;o.scale=(w,d,h);finish(o,c)
 return o
def taper(a,b,r,s,c):
 v=Vector(b)-Vector(a)
 bpy.ops.mesh.primitive_cone_add(vertices=12,radius1=r,radius2=s,depth=v.length,location=Vector(a)+v/2)
 o=bpy.context.object;o.rotation_euler=v.to_track_quat('Z','Y').to_euler();finish(o,c)
 return o
def sash(z,r,t,h,c):
 o=taper((0,0,z),(0,0,z+h),r,t,c);o.scale.y=.68
sash(.63,.42,.29,.35,navy)
sash(.63,.423,.417,.018,cream)
sash(.92,.29,.389,.54,navy)
for i in range(3):sash(.89+i*.05,.316,.32,.048,[ink,'8d5430',ink][i])
for s in [-1,1]:
 taper((s*.19,.18,1.46),(-s*.1,.205,1.02),.046,.025,cream)
 for z in (1.31,1.39,1.47):
  oval(s*.296,0,z,.157,.235,.083,ink)
  oval(s*.297,0,z-.036,.16,.237,.061,'bd7732')
 oval(s*.115,.19,1.76,.047,.02,.014,ink)
oval(0,0,1.735,.225,.219,.26,'c98259')
oval(0,-.05,1.823,.262,.253,.255,hair)
for i in range(19):
 a=i*math.tau/19
 x=.204*math.cos(a);y=.2*math.sin(a)
 taper((x,y-.048,1.925),(x*1.4-.04,y*1.27-.054,1.48+.22*math.sin(a)+random.random()*.16),.096,.003,hair)
oval(0,-.206,2.018,.133,.129,.126,gold)
for i in range(9):
 taper((0,-.2,2.05),(.08+random.uniform(-.19,.19),-.6+random.uniform(-.11,.11),1.86+random.random()*.24),.115,.002,hair)
for i in range(3):oval(0,0,1.48+i*.046,.328,.268,.08,gold).rotation_euler.y=.1*(-1)**i
for j in [-1,1]:
 v=[];f=[]
 for i in range(13):
  t=i/12
  for k in [-1,1]:v.append((-.12-.47*t+j*.14*t,-.16-t*(1+j*.2),1.51+.09*math.sin(t*8+j)-.13*t+k*.072))
  if i:f.append((i*2-2,i*2-1,i*2+1,i*2))
 m=bpy.data.meshes.new('Silk');m.from_pydata(v,[],f);o=bpy.data.objects.new('Scarf',m);bpy.context.collection.objects.link(o);finish(o,gold)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.join()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('ren.glb'),export_format='GLB')
