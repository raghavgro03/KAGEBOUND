"""Build a shared skinned base from the original Ren construction."""
exec(open('ren.py').read().split("bpy.ops.object.select_all")[0])
for obj in bpy.context.scene.objects:
 obj.name='Torso'
# Additional lamellar plates, embroidered waist, face and sleeves.
for side in [-1,1]:
 for i in range(6):
  z=1.06+i*.061
  for y in [-1,1]:
   oval(side*.137,y*(.185+i*.007),z,.153,.049,.053,ink if i%2 else navy)
   oval(side*.21,y*(.226+i*.007),z,.015,.012,.015,gold)
 for i in range(4):
  oval(side*.244,0,.91-i*.069,.144+i*.019,.232,.07,ink)
  oval(side*.244,0,.88-i*.069,.146+i*.019,.235,.047,gold)
 oval(side*.09,.212,1.765,.041,.018,.019,cream)
 oval(side*.09,.229,1.765,.012,.009,.014,ink)
oval(0,.214,1.706,.026,.026,.04,'c98259')
oval(0,.209,1.641,.048,.01,.008,'843e38')
for o in bpy.context.scene.objects: o.name='Chest'
bones={'Chest':((0,0,.92),(0,0,1.48),None)}
def section(name,a,b,r,t,c,parent):
 bones[name]=(a,b,parent)
 taper(a,b,r,t,c).name=name
 oval(*a,r,r,r,c).name=name
 for f in [.62,.74,.9]:
  pos=Vector(a).lerp(Vector(b),f)
  radius=r+(t-r)*f+.006
  taper(pos,pos+(Vector(b)-Vector(a))*.032,radius,radius,gold if f==.9 else ink).name=name
for s,side in [(-1,'Left'),(1,'Right')]:
 hip=(s*.16,0,.87); knee=(s*.18,.025,.45); foot=(s*.18,0,.127)
 section(side+'Leg',hip,knee,.157,.123,navy,None)
 section(side+'Boot',knee,foot,.124,.097,ink,side+'Leg')
 oval(s*.18,.07,.106,.12,.204,.104,ink).name=side+'Boot'
 shoulder=(s*.36,0,1.4); elbow=(s*.49,.08,1.11); hand=(s*.56,.52 if s>0 else .29,1.11 if s>0 else .89)
 section(side+'Arm',shoulder,elbow,.132,.153,navy,'Chest')
 section(side+'Cuff',elbow,hand,.117,.074,ink,side+'Arm')
 oval(*hand,.09,.09,.105,'c98259').name=side+'Cuff'
for o in list(bpy.context.scene.objects):
 group=o.vertex_groups.new(name=o.name.split('.')[0])
 group.add(list(range(len(o.data.vertices))),1,'REPLACE')
 for poly in o.data.polygons: poly.use_smooth=True
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.join()
body=bpy.context.object
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
body.name='Wanderer'
bpy.ops.object.armature_add(enter_editmode=True)
rig=bpy.context.object
ed=rig.data.edit_bones
ed.remove(ed[0])
for name,(a,b,parent) in bones.items():
 bone=ed.new(name);bone.head=a;bone.tail=b
 if parent: bone.parent=ed[parent]
bpy.ops.object.mode_set(mode='OBJECT')
body.parent=rig
body.modifiers.new('Skin','ARMATURE').object=rig
for c,m in mats.items():
 m.use_backface_culling=False
 shader=next(node for node in m.node_tree.nodes if node.type=="BSDF_PRINCIPLED")
 shader.inputs["Base Color"].default_value=m.diffuse_color
 shader.inputs["Metallic"].default_value=.42 if c==gold else .04
 if c==gold:m.metallic=.42
bpy.ops.export_scene.gltf(filepath=os.path.abspath('wanderer.glb'),export_format='GLB')
