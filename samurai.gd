extends RefCounted
# Skinned samurai built from lofted surfaces, plus a layered procedural animator.
# Characters face -Z. Bone rest bases are identity, so poses are plain rotations.

const BONES=[
 ["hips","",Vector3(0,.98,0)],["spine","hips",Vector3(0,1.12,0)],["chest","spine",Vector3(0,1.32,0)],
 ["head","chest",Vector3(0,1.60,0)],
 ["armL","chest",Vector3(-.235,1.48,0)],["foreL","armL",Vector3(-.285,1.18,0)],["handL","foreL",Vector3(-.305,.91,0)],
 ["armR","chest",Vector3(.235,1.48,0)],["foreR","armR",Vector3(.285,1.18,0)],["handR","foreR",Vector3(.305,.91,0)],
 ["thighL","hips",Vector3(-.11,.95,0)],["shinL","thighL",Vector3(-.12,.52,0)],["footL","shinL",Vector3(-.125,.10,0)],
 ["thighR","hips",Vector3(.11,.95,0)],["shinR","thighR",Vector3(.12,.52,0)],["footR","shinR",Vector3(.125,.10,0)],
]

static var weave: NoiseTexture2D
static var grain: NoiseTexture2D

static func noise_normal(freq,strength):
 var t=NoiseTexture2D.new()
 var n=FastNoiseLite.new()
 n.frequency=freq
 t.noise=n
 t.width=256
 t.height=256
 t.seamless=true
 t.as_normal_map=true
 t.bump_strength=strength
 return t

static func material(color,rough,metal,normal=null,depth=1.0):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(color)
 m.roughness=rough
 m.metallic=metal
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 if normal:
  m.normal_enabled=true
  m.normal_texture=normal
  m.normal_scale=depth
  m.uv1_triplanar=true
  m.uv1_scale=Vector3.ONE*5
 return m

static func palette(cloth,armor,trim,hair="17110f"):
 if not weave:
  weave=noise_normal(.22,5.0)
  grain=noise_normal(.04,2.0)
 return {
  "cloth":material(cloth,.93,0,weave,.7),
  "armor":material(armor,.32,.35,grain,.35),
  "trim":material(trim,.34,.85),
  "skin":material("b9805f",.62,0,grain,.15),
  "hair":material(hair,.55,0,weave,.5),
  "leather":material("1d1512",.7,0,grain,.6),
  "steel":material("d5dae0",.14,1.0),
  "straw":material("b69150",.95,0,weave,1.2),
 }

static func index_of(name):
 for i in BONES.size():
  if BONES[i][0]==name: return i
 return 0

# rings: [center, half_width, half_depth, bone, (second_bone, second_weight)]
static func loft(tools,mat,rings,sides=20,square=1.0,from=0.0,to=TAU):
 if not tools.has(mat):
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  st.set_smooth_group(0)
  tools[mat]=st
 var st: SurfaceTool=tools[mat]
 var grid=[]
 for r in rings.size():
  var ring=rings[r]
  var axis: Vector3=(rings[mini(r+1,rings.size()-1)][0]-rings[maxi(r-1,0)][0]).normalized()
  if axis==Vector3.ZERO: axis=Vector3.UP
  var side=Vector3.RIGHT-axis*axis.x
  side=side.normalized() if side.length()>.01 else Vector3.BACK
  var front=side.cross(axis).normalized()
  if front.z<0 and absf(axis.y)>.5: front=-front
  var row=[]
  for s in sides+1:
   var a=from+(to-from)*s/sides
   var c=cos(a)
   var d=sin(a)
   row.append(ring[0]+side*signf(c)*pow(absf(c),square)*ring[1]+front*signf(d)*pow(absf(d),square)*ring[2])
  grid.append(row)
 for r in rings.size()-1:
  for s in sides:
   for v in [[r,s],[r+1,s],[r+1,s+1],[r,s],[r+1,s+1],[r,s+1]]:
    var ring=rings[v[0]]
    var second=index_of(ring[4]) if ring.size()>4 else 0
    var w=ring[5] if ring.size()>4 else 0.0
    st.set_bones(PackedInt32Array([index_of(ring[3]),second,0,0]))
    st.set_weights(PackedFloat32Array([1.0-w,w,0,0]))
    st.add_vertex(grid[v[0]][v[1]])

static func commit(tools,mats):
 var mesh=ArrayMesh.new()
 for key in tools:
  var st: SurfaceTool=tools[key]
  st.index()
  st.generate_normals()
  st.commit(mesh)
  var k=mesh.get_surface_count()-1
  mesh.surface_set_material(k,mats[key])
  mesh.surface_set_name(k,key)
 return mesh

static func V(x,y,z): return Vector3(x,y,z)

static func body_mesh(mats,kind):
 var t={}
 # Torso: kimono underneath, lacquered cuirass over it.
 loft(t,"cloth",[[V(0,.90,0),.15,.11,"hips"],[V(0,1.02,0),.165,.115,"hips"],[V(0,1.14,0),.14,.1,"spine"],[V(0,1.32,0),.185,.125,"chest"],[V(0,1.44,0),.215,.12,"chest"],[V(0,1.52,0),.15,.095,"chest"],[V(0,1.55,0),.065,.062,"chest"]],24,.85)
 loft(t,"armor",[[V(0,1.11,0),.158,.122,"spine"],[V(0,1.2,0),.17,.13,"spine",  "chest",.4],[V(0,1.32,-.005),.205,.153,"chest"],[V(0,1.43,-.005),.212,.14,"chest"],[V(0,1.475,0),.17,.115,"chest"]],28,.7)
 for y in [1.14,1.19,1.24,1.29]:
  var w=.166+(y-1.14)*.26
  loft(t,"trim",[[V(0,y,0),w,w*.77,"spine","chest",clampf((y-1.14)*6,0,1)],[V(0,y+.009,0),w+.002,w*.775,"spine","chest",clampf((y-1.14)*6,0,1)]],28,.7)
 loft(t,"leather",[[V(0,1.045,0),.174,.128,"hips"],[V(0,1.115,0),.166,.126,"spine"]],28,.8)
 # Kusazuri: overlapping tassets around the hips.
 for panel in 6:
  var a=TAU*panel/6+PI/6
  for row in 3:
   var y=1.04-row*.085
   var grow=1.0+row*.11
   var bone="thighL" if cos(a)<-.3 else ("thighR" if cos(a)>.3 else "hips")
   var w=.22+row*.3
   loft(t,"armor",[[V(0,y,0),.176*grow,.134*grow,"hips",bone,w*.6],[V(0,y-.095,0),.19*grow,.148*grow,"hips",bone,w]],8,.85,a-.42,a+.42)
   loft(t,"trim",[[V(0,y-.084,0),.191*grow,.149*grow,"hips",bone,w],[V(0,y-.095,0),.193*grow,.151*grow,"hips",bone,w]],8,.85,a-.42,a+.42)
 # Neck and head.
 loft(t,"skin",[[V(0,1.50,0),.062,.062,"chest"],[V(0,1.60,0),.056,.058,"head"],[V(0,1.64,0),.058,.062,"head"]],18)
 var head=[[1.615,.028,.03,-.052],[1.64,.058,.066,-.03],[1.67,.076,.09,-.014],[1.71,.087,.1,-.004],[1.75,.092,.103,0],[1.79,.09,.102,.004],[1.825,.072,.084,.008],[1.848,.04,.048,.01],[1.855,.004,.004,.01]]
 var rings=[]
 for h in head: rings.append([V(0,h[0],h[3]),h[1],h[2],"head"])
 loft(t,"skin",rings,28,.92)
 loft(t,"skin",[[V(0,1.737,-.098),.008,.006,"head"],[V(0,1.70,-.116),.017,.012,"head"],[V(0,1.688,-.1),.012,.006,"head"]],10)
 for s in [-1,1]:
  loft(t,"leather",[[V(s*.016,1.742,-.101),.002,.004,"head"],[V(s*.035,1.738,-.098),.006,.005,"head"],[V(s*.055,1.742,-.09),.002,.003,"head"]],8)
  loft(t,"hair",[[V(s*.014,1.757,-.102),.002,.004,"head"],[V(s*.038,1.762,-.1),.005,.006,"head"],[V(s*.066,1.755,-.086),.001,.002,"head"]],8)
 loft(t,"leather",[[V(-.028,1.662,-.099),.002,.003,"head"],[V(0,1.664,-.107),.005,.004,"head"],[V(.028,1.662,-.099),.002,.003,"head"]],8)
 # Hair cap, open at the face, with a tied top knot.
 var cap=[[1.665,.092,.108],[1.73,.101,.115],[1.79,.1,.113]]
 rings=[]
 for h in cap: rings.append([V(0,h[0],.008),h[1],h[2],"head"])
 loft(t,"hair",rings,24,.95,-.25,PI+.25)
 loft(t,"hair",[[V(0,1.782,.006),.098,.112,"head"],[V(0,1.828,.01),.08,.093,"head"],[V(0,1.858,.012),.045,.052,"head"],[V(0,1.866,.012),.003,.003,"head"]],28)
 loft(t,"hair",[[V(0,1.855,.03),.025,.025,"head"],[V(0,1.895,.065),.033,.033,"head"],[V(0,1.875,.12),.022,.022,"head"],[V(0,1.80,.155),.004,.004,"head"]],14)
 # Arms, sode shoulder guards, gauntlets and hands.
 for s in [-1,1]:
  var n="L" if s<0 else "R"
  var arm="arm"+n
  var fore="fore"+n
  var hand="hand"+n
  loft(t,"cloth",[[V(s*.19,1.50,0),.075,.08,"chest"],[V(s*.245,1.45,0),.082,.084,arm],[V(s*.268,1.31,0),.072,.074,arm],[V(s*.285,1.19,0),.064,.066,arm,fore,.5],[V(s*.29,1.11,0),.072,.074,fore],[V(s*.3,.98,0),.052,.055,fore]],18)
  loft(t,"armor",[[V(s*.29,1.13,0),.062,.064,fore],[V(s*.297,1.02,0),.057,.059,fore],[V(s*.305,.915,0),.037,.04,fore]],16)
  for y in [1.105,.945]:
   loft(t,"trim",[[V(s*.293,y,0),.064,.066,fore],[V(s*.294,y-.012,0),.063,.065,fore]],16)
  for row in 4:
   var y=1.53-row*.062
   var x=s*(.238+row*.022)
   loft(t,"armor",[[V(x,y,0),.074,.108,arm],[V(x+s*.02,y-.072,0),.084,.118,arm]],14,.65,(-.5 if s>0 else PI-.5)*PI/PI-.85,(.5 if s>0 else PI+.5)+.85)
   loft(t,"trim",[[V(x+s*.018,y-.064,0),.084,.119,arm],[V(x+s*.02,y-.074,0),.086,.121,arm]],14,.65,(-.5 if s>0 else PI-.5)-.85,(.5 if s>0 else PI+.5)+.85)
  loft(t,"skin",[[V(s*.305,.915,0),.028,.035,hand],[V(s*.308,.865,-.004),.024,.048,hand],[V(s*.306,.825,-.012),.022,.04,hand],[V(s*.29,.80,-.018),.014,.025,hand],[V(s*.28,.793,-.02),.002,.003,hand]],14,.8)
  loft(t,"skin",[[V(s*.292,.89,-.03),.015,.016,hand],[V(s*.272,.855,-.05),.013,.013,hand],[V(s*.268,.828,-.05),.003,.003,hand]],10)
  # Hakama trousers, greaves and waraji.
  var thigh="thigh"+n
  var shin="shin"+n
  var foot="foot"+n
  var x=s*.115
  loft(t,"cloth",[[V(x*.7,1.0,0),.085,.1,"hips"],[V(x,.9,0),.105,.11,thigh],[V(x*1.05,.7,0),.115,.12,thigh],[V(x*1.08,.53,0),.098,.104,thigh,shin,.5],[V(x*1.1,.40,0),.108,.112,shin],[V(x*1.13,.29,0),.062,.066,shin]],22)
  loft(t,"armor",[[V(x*1.11,.50,-.005),.072,.078,shin],[V(x*1.12,.36,0),.069,.074,shin],[V(x*1.13,.14,0),.045,.05,shin]],18,.8)
  for y in [.46,.19]:
   loft(t,"leather",[[V(x*1.12,y,0),.078,.083,shin],[V(x*1.12,y-.025,0),.076,.081,shin]],18)
  loft(t,"leather",[[V(x*1.13,.15,0),.048,.053,shin,foot,.6],[V(x*1.14,.09,0),.05,.06,foot],[V(x*1.14,.055,-.02),.054,.07,foot]],16)
  loft(t,"leather",[[V(x*1.14,.055,.075),.042,.04,foot],[V(x*1.14,.055,-.04),.055,.048,foot],[V(x*1.14,.045,-.13),.052,.034,foot],[V(x*1.14,.035,-.175),.012,.012,foot]],16,.75)
  loft(t,"straw",[[V(x*1.14,.012,.085),.052,.012,foot],[V(x*1.14,.012,-.18),.052,.012,foot]],16,.6)
 if kind=="elder":
  loft(t,"cloth",[[V(0,.35,0),.27,.22,"hips"],[V(0,.75,0),.21,.17,"hips"],[V(0,1.08,0),.175,.125,"spine"]],28)
  loft(t,"straw",[[V(0,1.79,0),.34,.34,"head"],[V(0,1.855,0),.22,.22,"head"],[V(0,1.93,0),.012,.012,"head"]],36)
 return commit(t,mats)

static func extra(skeleton,bone,mesh):
 var at=BoneAttachment3D.new()
 skeleton.add_child(at)
 at.bone_name=bone
 var holder=Node3D.new()
 at.add_child(holder)
 holder.position=-BONES[index_of(bone)][2]
 var inst=MeshInstance3D.new()
 inst.mesh=mesh
 holder.add_child(inst)
 return inst

# Head and back ornaments. Each boss and hero gets a different silhouette.
static func ornament(mats,style):
 var t={}
 match style:
  "mane":
   for i in 9:
    var x=(i-4)*.021
    loft(t,"hair",[[V(x,1.82,.07),.018,.012,"head"],[V(x*1.5,1.62,.155),.026,.016,"head"],[V(x*1.9,1.36,.19),.018,.012,"head"],[V(x*2.1,1.18,.185),.002,.002,"head"]],10)
  "crescent","horns":
   var spread=.19 if style=="crescent" else .11
   for s in [-1,1]:
    loft(t,"trim",[[V(s*.02,1.815,-.105),.016,.006,"head"],[V(s*spread*.65,1.875,-.11),.019,.005,"head"],[V(s*spread,1.96,-.095),.012,.004,"head"],[V(s*spread*.92,2.04,-.08),.001,.001,"head"]],10)
  "helmet":
   loft(t,"armor",[[V(0,1.775,.005),.118,.128,"head"],[V(0,1.83,.008),.11,.12,"head"],[V(0,1.875,.01),.072,.08,"head"],[V(0,1.9,.01),.006,.006,"head"]],28)
   for row in 3:
    var y=1.775-row*.035
    loft(t,"armor",[[V(0,y,.01),.118+row*.022,.128+row*.022,"head"],[V(0,y-.043,.012),.14+row*.022,.15+row*.022,"head"]],24,1.0,-.35,PI+.35)
   loft(t,"leather",[[V(0,1.69,-.075),.068,.042,"head"],[V(0,1.645,-.068),.052,.044,"head"],[V(0,1.615,-.05),.022,.022,"head"]],18,.85)
  "banner":
   loft(t,"leather",[[V(0,1.2,.17),.012,.012,"chest"],[V(0,2.45,.24),.009,.009,"chest"]],8)
   loft(t,"cloth",[[V(0,1.75,.205),.17,.006,"chest"],[V(0,2.1,.24),.175,.02,"chest"],[V(0,2.44,.245),.17,.006,"chest"]],16,.3)
  "cape":
   var rings=[]
   for i in 8:
    var u=i/7.0
    rings.append([V(0,1.49-u*.56,.06+u*.13),.17+u*.045,.11+u*.05+sin(u*9)*.012,"chest","hips",u*.7])
   loft(t,"cloth",rings,24,1.0,.75,PI-.75)
 return commit(t,mats)

static func katana(mats):
 var t={}
 var blade=[]
 for i in 17:
  var u=i/16.0
  var taper=1.0 if u<.9 else maxf(.04,(1.0-u)*10)
  blade.append([V(0,.14+u*.86,-.085*u*u),.0045*taper+.0004,.021*taper*(1-.2*u),"hips"])
 loft(t,"steel",blade,4,1.0)
 loft(t,"trim",[[V(0,.108,0),.01,.014,"hips"],[V(0,.142,0),.008,.024,"hips"]],10,.7)
 loft(t,"leather",[[V(0,.098,0),.002,.002,"hips"],[V(0,.099,0),.055,.058,"hips"],[V(0,.111,0),.055,.058,"hips"],[V(0,.112,0),.002,.002,"hips"]],24)
 loft(t,"cloth",[[V(0,-.17,.004),.017,.022,"hips"],[V(0,.098,0),.016,.022,"hips"]],14,.8)
 for i in 7:
  var y=-.14+i*.033
  loft(t,"trim",[[V(0,y,0),.0182,.0232,"hips"],[V(0,y+.006,0),.0182,.0232,"hips"]],14,.8)
 loft(t,"trim",[[V(0,-.2,.004),.006,.009,"hips"],[V(0,-.17,.004),.019,.024,"hips"]],14)
 var mesh=commit(t,mats)
 var node=MeshInstance3D.new()
 node.mesh=mesh
 return node

static func build(parent,mats,kind="samurai"):
 var skeleton=Skeleton3D.new()
 skeleton.name="skeleton"
 parent.add_child(skeleton)
 var skin=Skin.new()
 for i in BONES.size():
  var b=BONES[i]
  skeleton.add_bone(b[0])
  var origin: Vector3=b[2]
  if b[1]!="":
   var p=index_of(b[1])
   skeleton.set_bone_parent(i,p)
   origin-=BONES[p][2]
  skeleton.set_bone_rest(i,Transform3D(Basis(),origin))
  skeleton.set_bone_pose_position(i,origin)
  skin.add_bind(i,Transform3D(Basis(),-b[2]))
 var body=MeshInstance3D.new()
 body.name="body"
 body.mesh=body_mesh(mats,kind)
 body.skin=skin
 skeleton.add_child(body)
 body.skeleton=NodePath("..")
 var grip=null
 if kind!="elder":
  var at=BoneAttachment3D.new()
  skeleton.add_child(at)
  at.bone_name="handR"
  grip=Node3D.new()
  at.add_child(grip)
  grip.position=Vector3(-.012,-.075,-.012)
  grip.rotation.x=-1.75
  grip.add_child(katana(mats))
 return {"skeleton":skeleton,"body":body,"grip":grip,"mats":mats}

# ---- Animation -------------------------------------------------------------
# A pose is bone -> Vector3 euler. "drop" lowers the hips.
const READY={
 "hips":Vector3(0,.18,0),"spine":Vector3(-.05,-.08,0),"chest":Vector3(-.03,-.08,0),"head":Vector3(.04,-.02,0),
 "armR":Vector3(.42,0,-.12),"foreR":Vector3(.72,0,-.18),"handR":Vector3(0,0,-.1),
 "armL":Vector3(.5,0,.3),"foreL":Vector3(.82,0,.5),"handL":Vector3.ZERO,
 "thighL":Vector3(.22,0,-.07),"shinL":Vector3(-.3,0,0),"footL":Vector3(.08,0,0),
 "thighR":Vector3(-.16,0,.08),"shinR":Vector3(-.2,0,0),"footR":Vector3(.34,0,0),
}
# Three cuts, each as anticipation -> contact -> follow-through.
const CUTS=[
 [{"armR":Vector3(2.5,0,.1),"foreR":Vector3(.7,0,0),"armL":Vector3(2.3,0,.45),"foreL":Vector3(.9,0,.4),"chest":Vector3(.2,-.45,0)},
  {"armR":Vector3(1.15,0,-.3),"foreR":Vector3(.15,0,-.1),"armL":Vector3(1.0,0,.6),"foreL":Vector3(.4,0,.4),"chest":Vector3(-.28,.2,0),"thighL":Vector3(.55,0,0),"shinL":Vector3(-.55,0,0)},
  {"armR":Vector3(.3,0,-.55),"foreR":Vector3(.2,0,-.2),"armL":Vector3(.2,0,.6),"foreL":Vector3(.5,0,.5),"chest":Vector3(-.4,.6,0),"thighL":Vector3(.5,0,0),"shinL":Vector3(-.6,0,0)}],
 [{"armR":Vector3(1.1,0,-1.0),"foreR":Vector3(1.0,.4,-.5),"armL":Vector3(.9,0,-.1),"foreL":Vector3(1.2,0,.6),"chest":Vector3(0,.8,0)},
  {"armR":Vector3(1.3,0,.2),"foreR":Vector3(.2,0,0),"armL":Vector3(.8,0,.3),"foreL":Vector3(.8,0,.3),"chest":Vector3(-.12,-.15,0),"thighR":Vector3(.3,0,.1),"shinR":Vector3(-.35,0,0)},
  {"armR":Vector3(1.0,0,1.1),"foreR":Vector3(.4,0,.2),"armL":Vector3(.3,0,-.4),"foreL":Vector3(.6,0,.1),"chest":Vector3(-.1,-.85,0)}],
 [{"armR":Vector3(3.0,0,0),"foreR":Vector3(.6,0,0),"armL":Vector3(2.85,0,.4),"foreL":Vector3(.8,0,.4),"chest":Vector3(.34,0,0),"spine":Vector3(.15,0,0),"drop":Vector3(.03,0,0)},
  {"armR":Vector3(1.0,0,-.22),"foreR":Vector3(.1,0,0),"armL":Vector3(.9,0,.5),"foreL":Vector3(.3,0,.3),"chest":Vector3(-.4,0,0),"spine":Vector3(-.25,0,0),"thighL":Vector3(.85,0,0),"shinL":Vector3(-.95,0,0),"thighR":Vector3(-.45,0,0),"drop":Vector3(-.17,0,0)},
  {"armR":Vector3(.45,0,-.2),"foreR":Vector3(.1,0,0),"armL":Vector3(.4,0,.5),"foreL":Vector3(.3,0,.3),"chest":Vector3(-.5,0,0),"spine":Vector3(-.3,0,0),"thighL":Vector3(.9,0,0),"shinL":Vector3(-1.05,0,0),"thighR":Vector3(-.45,0,0),"drop":Vector3(-.21,0,0)}],
]
const PARRY={"armR":Vector3(1.25,0,-.5),"foreR":Vector3(1.35,0,-.7),"handR":Vector3(0,0,-.55),"armL":Vector3(1.3,0,.35),"foreL":Vector3(1.1,0,.5),"chest":Vector3(.06,-.25,0),"thighL":Vector3(.4,0,-.08),"shinL":Vector3(-.55,0,0),"drop":Vector3(-.07,0,0)}
const HIT={"chest":Vector3(.42,.2,0),"spine":Vector3(.2,0,0),"head":Vector3(.35,-.2,0),"armR":Vector3(.2,0,.3),"armL":Vector3(.2,0,-.3),"shinL":Vector3(-.5,0,0),"drop":Vector3(-.08,0,0)}

static func overlay(pose,layer,weight):
 for key in layer:
  pose[key]=pose.get(key,Vector3.ZERO).lerp(layer[key],weight)

# s: stride, move, run, phase (0..1 cut progress or -1), combo, guard, windup, hit, roll, clock
static func animate(rig,s,dt):
 var skeleton: Skeleton3D=rig.skeleton
 var pose=READY.duplicate()
 pose["drop"]=Vector3(-.035,0,0)
 var breathe=sin(s.get("clock",0.0)*2.1)
 pose.chest+=Vector3(breathe*.018,0,0)
 var move=s.get("move",0.0)
 if move>0:
  var a=s.get("stride",0.0)
  var run=s.get("run",0.0)
  var amp=lerpf(.52,.85,run)
  for side in [["L",0.0],["R",PI]]:
   var p=a+side[1]
   pose["thigh"+side[0]]=Vector3(sin(p)*amp+.1*run,0,0)
   pose["shin"+side[0]]=Vector3(-.12-maxf(0,cos(p))*lerpf(.75,1.35,run),0,0)
   pose["foot"+side[0]]=Vector3(-sin(p)*amp*.35+.1,0,0)
  pose.hips=Vector3(0,sin(a)*.1,sin(a)*.025)
  pose.chest=Vector3(-.06-.22*run,-sin(a)*.14,0)
  pose["drop"]=Vector3(absf(cos(a))*lerpf(.025,.055,run)-.045,0,0)
  if run>0:
   overlay(pose,{"armR":Vector3(-.35-sin(a)*.25,0,.12),"foreR":Vector3(.7,0,0),"armL":Vector3(sin(a)*.65,0,-.08),"foreL":Vector3(.95,0,0)},run)
 var speed=16.0
 var phase=s.get("phase",-1.0)
 if phase>=0:
  var cut=CUTS[s.get("combo",0)%3]
  if phase<.22: overlay(pose,cut[0],smoothstep(0.0,1.0,phase/.22))
  elif phase<.46:
   overlay(pose,cut[0],1.0)
   overlay(pose,cut[1],pow((phase-.22)/.24,.7))
  elif phase<.72:
   overlay(pose,cut[1],1.0)
   overlay(pose,cut[2],smoothstep(0.0,1.0,(phase-.46)/.26))
  else:
   overlay(pose,cut[2],1.0-smoothstep(0.0,1.0,(phase-.72)/.28)*.8)
  speed=38.0
 if s.get("guard",false):
  overlay(pose,PARRY,1.0)
  speed=34.0
 var windup=s.get("windup",0.0)
 if windup>0:
  overlay(pose,CUTS[s.get("combo",0)%3][0],windup)
 var hit=s.get("hit",0.0)
 if hit>0: overlay(pose,HIT,minf(1.0,hit*4))
 var roll=s.get("roll",0.0)
 if roll>0: overlay(pose,{"spine":Vector3(-.55,0,0),"chest":Vector3(-.45,0,0),"head":Vector3(.3,0,0),"thighL":Vector3(1.1,0,0),"shinL":Vector3(-1.3,0,0),"thighR":Vector3(-.2,0,0),"shinR":Vector3(-1.0,0,0),"drop":Vector3(-.32,0,0)},1.0)
 var blend=1.0-exp(-speed*dt)
 for i in BONES.size():
  var e: Vector3=pose.get(BONES[i][0],Vector3.ZERO)
  var target=Quaternion.from_euler(e)
  skeleton.set_bone_pose_rotation(i,skeleton.get_bone_pose_rotation(i).slerp(target,blend))
 var hips=skeleton.get_bone_rest(0).origin+Vector3.UP*pose.drop.x
 skeleton.set_bone_pose_position(0,skeleton.get_bone_pose_position(0).lerp(hips,blend))
