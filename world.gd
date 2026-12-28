extends Node3D
@onready var cam=Camera3D.new()
@onready var ui=CanvasLayer.new()
var hero
var foes=[]
var yaw=0.0
var pitch=.21
var distance=3.0
var shoulder=preload("res://integration/shoulder.gd").new()
var capture_grace=0
var pace=5.0
var stride=0.0
var muted=false
var lightweight=false
var status_line
var resources=[]
var audio_pool=[]
var audio_index=0
var auto_run=false
var hp=100
var spirit=100.0
var roll=0.0
var guard=0.0
var swing=0.0
var charge=0.0
var combo=0
var ult=0
var time=0.0
var state="title"
var task_label
var hud
var message
var menu
var bars=[]
var stage=0
var names_list=["Kuroha","Suzu","Ibara","Kagami","Nuime","Sakuya","Rengan","Shion"]
var zones=["Forest of Lost Souls","Abandoned Bell Temple","Poisoned Bamboo Valley","Palace of Mirrors","Forgotten Puppet Village","Valley of Eternal Dreams","Floating Ruins","Eclipse Citadel"]
var paints=["786699","cf5742","83b94c","92dbfc","c63b46","c083da","eab855","984fde"]
var book
var caption
var page=0
var gallery=false
var previous=""
var testing=false
var hazard=null
var timer=3.0
var warned=0.0
var info
var seal
var bossbar
var file="user://eclipse_progress.txt"
var dash=Vector3.ZERO
var materials={}
const ROSTER=["Ren","Aya","Goro","Sora","Yuki","Daichi","Hana","Akio"]
const ARTS=["Storm","Tide","Ember","Wind","Frost","Stone","Bloom","Light"]
const SILK=["192947","247a76","8a3027","597356","425785","744631","aa344c","eee5ca"]
const AURA=["65edff","53f7ce","ff602c","acf2ae","a6caff","ffaf59","ff89ae","ffe795"]
const HAIR=["121226","ede4c9","241524","7c573e","101736","382526","391627","161525"]
var chosen=0
var rig
var body
var markers={}
var ward=0.0
var cinematic=0.0
var geometry={}
func equip(i):
 chosen=i
 get_tree().set_meta("chosen",i)
 for k in body.mesh.get_surface_count():
  var mat=body.mesh.surface_get_material(k)
  var palette={"1a2542":SILK[i],"ef9b20":AURA[i],"121226":HAIR[i]}
  if mat.resource_name in palette:
   var color=mat.duplicate()
   color.albedo_color=Color(palette[mat.resource_name])
   body.set_surface_override_material(k,color)
 hero.scale=Vector3(1.22,1.07,1.14) if i in [2,5] else Vector3.ONE
 hero.get_node("mane").visible=i in [1,4,6,7]
 hero.get_node("crown").visible=i in [2,5,7]
 hud.text=ROSTER[i]+"   /   "+ARTS[i]
func cast():
 var tint=AURA[chosen]
 effect(hero.position,5,tint)
 match chosen:
  1: hp=mini(100,hp+12)
  3: spirit+=20
  5: ward=3
  6: hp=mini(100,hp+20)
  7: ult=mini(100,ult+25)
 for e in foes:
  if e.p.position.distance_to(hero.position)>5 or (e.boss and foes.size()>1): continue
  if chosen==4:
   cancel_warning(e.p)
   e.wind=0
   e.wait=2
   e.freeze=1.5
  if chosen==3: e.p.position+=(e.p.position-hero.position).normalized()*1.8
 strike([45,36,62,30,35,38,26,39][chosen],5)

func part(root,pos,size,col,roundness=false):
 var p=MeshInstance3D.new()
 if geometry.has(roundness):
  p.mesh=geometry[roundness]
 elif roundness:
  var mesh=SphereMesh.new()
  mesh.radial_segments=9
  mesh.rings=5
  p.mesh=mesh
 else:
  p.mesh=BoxMesh.new()
 geometry[roundness]=p.mesh
 if not materials.has(col):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(col)
  if col in ["65edff","ff4961","ffcc69"]:
   m.emission_enabled=true
   m.emission=Color(col)
  materials[col]=m
 p.material_override=materials[col]
 root.add_child(p)
 p.position=pos
 p.scale=size
 return p
func pivot(root,pos):
 var p=Node3D.new()
 root.add_child(p)
 p.position=pos
 return p
var land
var frontier=0
var quest=0
var resident
var token
var sun
var sounds=[]
func build():
 var tint=paints[stage]
 seed(56)
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("ffdfc6")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("ffe6ec")
 env.ambient_light_energy=.52
 env.fog_enabled=true
 env.fog_light_color=Color("e9c3cb").lerp(Color(tint),.54)
 env.fog_density=.022
 cam.environment=env
 add_child(cam)
 sun=DirectionalLight3D.new()
 add_child(sun)
 sun.rotation_degrees=Vector3(-42,-33,0)
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=42
 sun.light_color=Color("ffecd4")
 land=pivot(self,Vector3.ZERO)
 for region in 8:
  var root=pivot(land,Vector3(0,0,-41.76*region))
  landscape(root,region)
  batch(root)
 resident=pivot(self,Vector3(-3,0,6))
 contact_shadow(resident)
 part(resident,Vector3(0,.75,0),Vector3(.82,1.57,.65),"783e38",true)
 part(resident,Vector3(0,1.66,0),Vector3(.49,.55,.49),"da996c",true)
 part(resident,Vector3(0,1.92,0),Vector3(1.22,.32,1.22),"d9ac58",true)
 token=pivot(self,Vector3(3,1,-14))
 part(token,Vector3.ZERO,Vector3(.48,.48,.48),"ffcc69").rotation.z=.78
 for n in 4: sounds.append(make_sound(n))
 for i in 6:
  var player=AudioStreamPlayer.new()
  add_child(player)
  audio_pool.append(player)
func batch(root):
 var groups={}
 for node in root.find_children("*","MeshInstance3D",true,false):
  var key=[node.mesh,node.material_override]
  if not groups.has(key): groups[key]=[]
  groups[key].append(root.global_transform.affine_inverse()*node.global_transform)
 for node in root.get_children(): node.free()
 for key in groups:
  var inst=MultiMeshInstance3D.new()
  var data=MultiMesh.new()
  data.transform_format=MultiMesh.TRANSFORM_3D
  data.mesh=key[0]
  data.instance_count=groups[key].size()
  for i in data.instance_count: data.set_instance_transform(i,groups[key][i])
  inst.multimesh=data
  inst.material_override=key[1]
  inst.visibility_range_end=95
  root.add_child(inst)
func landscape(root,stage):
 var tint=paints[stage]
 part(root,Vector3(0,-.21,-9.8),Vector3(140,.4,41.76),"809567")
 for i in 42:
  part(root,Vector3([-1,1].pick_random()*randf_range(25,54),0,-randf_range(-10,30)),Vector3(21,randf_range(14,53),18),"616483",true)
 for i in 24:
  for j in range(-2,3):
   part(root,Vector3(j*1.86,.001,10-i*1.74),Vector3(1.83,.04,1.71),["bba795","ad9c94","cdbba5"].pick_random())
 for i in 26:
  var side=1 if i%2 else -1
  var x=side*randf_range(5.55,6.8)
  var z=8-3*(i/2)
  var h=randf_range(2,6)
  if stage==2:
   for k in 5:
    part(root,Vector3(x+randf_range(-.7,.7),4,z+k*.52),Vector3(.17,10,.17),"536c37").rotation.z=randf_range(-.14,.14)
  elif stage==3 or stage==6:
   part(root,Vector3(x,h*.42,z),Vector3(1,h,1),tint).rotation.z=sin(i)*.36
  elif stage==5 or stage==0:
   part(root,Vector3(x,h*.5,z),Vector3(.39,h,.39),"382a36")
   part(root,Vector3(x,h,z),Vector3(3.6,2.25,3.4),tint,true)
  else:
   part(root,Vector3(x,1.1,z),Vector3(.34,2.2,.34),"342231")
   part(root,Vector3(x,2.3,z),Vector3(.65,.88,.65),"ffcc69",true)
   part(root,Vector3(x,2.82,z),Vector3(.89,.19,.89),"251932")
 for i in 4:
  part(root,Vector3(17,1.4+i*2.7,-34),Vector3(11-i*2,2.8,7),"472333")
  part(root,Vector3(17,2.9+i*2.7,-34),Vector3(14-i*2,.48,9),"252335")
  for j in [-1,0,1]:
   part(root,Vector3(17+j*1.65,1.6+i*2.7,-30.43),Vector3(.88,1.32,.12),"ffcc69")
 if stage==7:
  part(root,Vector3(0,15,-38),Vector3(16,16,1),"221831",true)
  part(root,Vector3(0,15,-39),Vector3(17,17,1),"ff4961",true)
 for side in [-1,1]:
  for i in (7 if stage==0 or stage==4 else 0):
   var h=pivot(root,Vector3(side*10,0,8-i*6))
   part(h,Vector3(0,1.6,0),Vector3(5,3.2,5),"e4b785")
   for j in [-2,0,2]:
    part(h,Vector3(-side*2.51,1.6,j),Vector3(.16,3.2,.17),"522f35")
   for j in 5:
    part(h,Vector3(0,3.25+j*.32,0),Vector3(6.7-j*.41,.35,6-j*.87),"293049")
   part(h,Vector3(-side*2.85,2,0),Vector3(.45,.82,.45),"ffcc69",true)
   var tree=pivot(root,Vector3(side*6.4,0,5-i*6))
   part(tree,Vector3(0,2,0),Vector3(.46,4,.48),"402738")
   for j in 8:
    part(tree,Vector3(randf_range(-1.9,1.9),randf_range(3.3,5.4),randf_range(-1.5,1.5)),Vector3(3.6,2.25,3.5),["e37f9a","f9a2af","ffd1cc"].pick_random(),true)
  for z in [-6,-25]:
   part(root,Vector3(side*4.7,3,z),Vector3(.52,6,.52),"b83325")
 for z in [-6,-25]:
  for y in [4.5,5.8,6.2]:
   part(root,Vector3(0,y,z),Vector3(2*y+.9,.38,.53),"282337" if y>6 else "be3724")
 for i in 220:
  part(root,Vector3(randf_range(-6,6),.04,randf_range(-30,10)),Vector3(.12,.025,.07),"ffb0ba",true)
var contact_material
func contact_shadow(actor):
 if not contact_material:
  var fade=GradientTexture2D.new()
  fade.gradient=Gradient.new()
  fade.gradient.colors=PackedColorArray([Color("191327a0"),Color("19132700")])
  fade.fill=GradientTexture2D.FILL_RADIAL
  fade.fill_from=Vector2(.5,.5)
  fade.fill_to=Vector2(1,.5)
  contact_material=StandardMaterial3D.new()
  contact_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  contact_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  contact_material.albedo_texture=fade
 var shadow=MeshInstance3D.new()
 shadow.mesh=PlaneMesh.new()
 shadow.mesh.size=Vector2(1.55,1.08)
 shadow.material_override=contact_material
 shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 actor.add_child(shadow)
 shadow.position.y=.035

func fighter(pos,enemy):
 var p=pivot(self,pos)
 var cloth=paints[stage] if enemy else "20284a"
 var skin="302533" if enemy else "e4ab82"
 var trim="ff4961" if enemy else "efa539"
 if not enemy:
  var model=GLTFDocument.new()
  var source=GLTFState.new()
  if model.append_from_file("res://wanderer.glb",source)==OK:
   p.add_child(model.generate_scene(source))
   rig=p.find_children("*","Skeleton3D",true,false)[0]
   body=p.find_children("*","MeshInstance3D",true,false)[0]
   var mane=pivot(p,Vector3.ZERO)
   mane.name="mane"
   var crown=pivot(p,Vector3.ZERO)
   crown.name="crown"
   for side in [-1,1]:
    part(mane,Vector3(side*.14,1.56,.265),Vector3(.18,1.1,.21),"261c34",true).rotation.x=-.24
    part(crown,Vector3(side*.2,2,0),Vector3(.055,.43,.06),"ffcc69").rotation.z=-side*.8
 else:
  part(p,Vector3(0,1.15,0),Vector3(.69,.86,.52),cloth,true)
  part(p,Vector3(0,1.76,0),Vector3(.51,.61,.52),skin,true)
  for k in 4:
   part(p,Vector3(0,.85+k*.13,0),Vector3(.81-k*.04,.1,.56),"241b35")
 for s in [-1,1]:
  if enemy: part(p,Vector3(s*.11,1.77,-.22),Vector3(.09,.04,.06),trim)
  var leg=pivot(p,Vector3(s*.18,.85,0))
  leg.name="left" if s<0 else "right"
  if enemy: part(leg,Vector3(0,-.3,0),Vector3(.31,.63,.39),cloth)
  if enemy: part(leg,Vector3(0,-.7,-.05),Vector3(.24,.29,.39),"221a28")
  if enemy:
   part(p,Vector3(s*.53,1.48,.35),Vector3(.42,1.53,.23),"211b31").rotation.z=-s*.65
 var arm=pivot(p,Vector3(.36,1.4,0))
 arm.name="arm"
 if enemy: part(p,Vector3(-.41,1.21,0),Vector3(.23,.63,.32),cloth)
 if enemy: part(arm,Vector3(.16,-.19,-.2),Vector3(.28,.31,.72),cloth).rotation.x=-.5
 var mount=arm
 if not enemy:
  mount=BoneAttachment3D.new()
  rig.add_child(mount)
  mount.bone_name="RightCuff"
 var blade=pivot(mount,Vector3(.2,-.29,-.52) if enemy else Vector3(0,.446,0))
 blade.rotation.z=-1.24
 var doc=GLTFDocument.new()
 var data=GLTFState.new()
 if not enemy and FileAccess.file_exists("res://blade.glb") and doc.append_from_file("res://blade.glb",data)==OK:
  blade.add_child(doc.generate_scene(data))
  for mesh in blade.find_children("*","MeshInstance3D",true,false):
   for surface in mesh.mesh.get_surface_count():
    var metal=mesh.mesh.surface_get_material(surface).duplicate()
    metal.albedo_color=Color({"Indigo":"172141","Gilt":"edb253","Stormsteel":"99e7ff"}.get(metal.resource_name,"cccccc"))
    metal.metallic=.48
    metal.roughness=.25
    mesh.set_surface_override_material(surface,metal)
 else:
  part(blade,Vector3(0,.74,0),Vector3(.064,1.52,.048),"ff4961" if enemy else "65edff")
  part(blade,Vector3(0,.14,0),Vector3(.27,.06,.18),"e0af51")
 contact_shadow(p)
 return p
func rect(x,y,w,h,color):
 var r=ColorRect.new()
 ui.add_child(r)
 r.position=Vector2(x,y)
 r.size=Vector2(w,h)
 r.color=Color(color)
 return r
func label(x,y,txt,n):
 var l=Label.new()
 ui.add_child(l)
 l.position=Vector2(x,y)
 l.text=txt
 l.add_theme_font_size_override("font_size",n)
 l.add_theme_color_override("font_color",Color("fff0c8"))
 l.add_theme_constant_override("outline_size",6)
 return l
func _ready():
 testing="--test" in OS.get_cmdline_user_args()
 var args=OS.get_cmdline_user_args()
 if "--journey-capture" in args or "--journey-test" in args: call_deferred("key",KEY_J)
 auto_run="--benchmark" in args or "--capture" in args or "--controls" in args
 muted=get_tree().get_meta("muted",false)
 if "--road" in args or auto_run: file="user://road_check.txt"
 if "--campaign" in args:
  file="user://test_campaign.txt"
  if not get_tree().has_meta("campaign_started"):
   get_tree().set_meta("campaign_started",true)
   FileAccess.open(file,FileAccess.WRITE).store_string("0")
 if not testing and FileAccess.file_exists(file): stage=clampi(FileAccess.get_file_as_string(file).to_int(),0,7)
 if "--road" in args or auto_run: stage=0
 build()
 hero=fighter(Vector3(0,0,7),false)
 frontier=stage
 enter_region(stage)
 add_child(ui)
 rect(24,22,312,120,"100f20df")
 rect(24,22,3,120,"dfae65")
 hud=label(42,29,"",20)
 for i in 3:
  var y=68+i*24
  label(42,y-7,["HP","SP","ULT"][i],13)
  rect(84,y,192,7,"484052")
  bars.append(rect(84,y,192,7,["ed6976","67dfe5","ffc060"][i]))
  resources.append(label(286,y-7,"",13))
 message=label(380,32,"",20)
 message.custom_minimum_size.x=520
 message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 rect(24,656,1232,42,"100f20d9")
 label(42,665,"WASD   Move     Shift   Sprint     LMB   Slash     F   Parry     Space   Dodge     Q / R   Arts     1–8   Switch     E   Talk     M   Map     Esc   Pause",16)
 status_line=label(985,30,"",15)
 quality(get_tree().get_meta("low","Intel" in RenderingServer.get_video_adapter_name() or "--low" in args))
 menu=TextureRect.new()
 ui.add_child(menu)
 var art=Image.new()
 art.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://title.jpg"))
 menu.texture=ImageTexture.create_from_image(art)
 menu.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 menu.size=Vector2(1280,720)
 var panel=ColorRect.new()
 menu.add_child(panel)
 panel.color=Color("171426")
 panel.position=Vector2(0,277)
 panel.size=Vector2(550,307)
 info=label(40,302,"K A G E B O U N D    /    "+str(stage)+" seals\n"+zones[stage]+"  -  "+names_list[stage]+"\n\nJ   Open world   /   Eight heroes\nEnter   Road trials     G   Art     M   Map\nEsc   Exit",22)
 info.reparent(menu)
 equip(get_tree().get_meta("chosen",0))
 update_cam()
 task_label=label(30,188,"",17)
 seal=label(30,153,"",17)
 bossbar=rect(430,79,390,8,"d43a59")
 bossbar.hide()
 book=TextureRect.new()
 ui.add_child(book)
 book.size=Vector2(1280,720)
 book.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 book.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 book.hide()
 caption=label(25,680,"",19)
 if "--campaign" in OS.get_cmdline_user_args(): call_deferred("campaign_check")
 if "--benchmark" in args: call_deferred("benchmark")
 if "--controls" in args: call_deferred("controls_check")
 if "--road" in args: call_deferred("road_check")
 if "--capture" in args: call_deferred("capture_run")
 if testing:
  if get_tree().has_meta("restart"):
   assert(hp==100 and foes.size()==3 and state=="title")
   print("RESTART PASS")
   get_tree().quit()
  else: call_deferred("run_checks")
func enter_region(index):
 stage=index
 land.position.z=41.76*stage
 cam.environment.fog_light_color=Color("e9c3cb").lerp(Color(paints[stage]),.54)
 sun.light_energy=.85 if stage in [0,3,6] else .56
 resident.visible=stage in [0,4]
 quest=get_tree().get_meta("quest"+str(stage),0)
 token.visible=resident.visible and quest==1
 timer=3
 if stage<frontier: return
 for i in 3:
  var p=fighter([Vector3(-1,0,0),Vector3(2,0,-10),Vector3(0,0,-22)][i],true)
  if i==2:
   p.scale*=1.34
   for side in [-1,1]:
    match stage:
     0,5:
      for k in 5:
       part(p,Vector3(side*(.82+k*.13),1.25+k*.11,.28),Vector3(.32,1.44,.14),paints[stage],true).rotation.z=-side*(.54+k*.17)
     1:
      part(p,Vector3(side*.58,1.2,0),Vector3(.42,.46,.42),"ffcc69",true)
     2,7:
      part(p,Vector3(side*.22,2.13,0),Vector3(.12,.7,.13),"27243a").rotation.z=-side*.45
     3,6:
      for k in 4:
       part(p,Vector3(side*(1+.3*sin(k)),.5+k*.6,0),Vector3(.26,.42,.26),paints[stage]).rotation.z=.72
     4:
      for k in 3:
       part(p,Vector3(side*.85,.75+k*.55,.32),Vector3(1.5,.09,.12),"bc3348").rotation.z=side*(k-1)*.66
  foes.append({"p":p,"hp":240+stage*20 if i==2 else 60,"wait":.6,"wind":0.0,"boss":i==2,"phase":false})

func travel(direction):
 hero.position.z+=direction*41.76
 enter_region(stage+direction)
 update_cam()
func errand():
 if not resident.visible: return
 var near=hero.position.distance_to(resident.position)<2.2
 if near and quest==0: quest=1
 elif quest==1 and hero.position.distance_to(token.position)<2.2: quest=2
 elif near and quest==2:
  quest=3
  hp=100
  ult=100
  cue(2)
 get_tree().set_meta("quest"+str(stage),quest)
 token.visible=quest==1
func make_sound(n):
 var wav=AudioStreamWAV.new()
 wav.mix_rate=22050
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 var bytes=PackedByteArray()
 bytes.resize(22050)
 var rng=RandomNumberGenerator.new()
 rng.seed=31
 var noise=0.0
 for i in 11025:
  var t=i/22050.0
  noise=lerpf(noise,rng.randf_range(-1,1),.17)
  var sample=[noise*sin(t*TAU)*exp(-6*t),sin(TAU*(128*t-107*t*t))*exp(-12*t),(sin(3950*t)+.44*sin(7895*t))*exp(-8*t),noise*exp(-30*t)+.25*sin(480*t)*exp(-34*t)][n]
  bytes.encode_s16(i*2,int(sample*12000*minf(1,t*400)))
 wav.data=bytes
 return wav
func cue(n):
 if muted or DisplayServer.get_name()=="headless": return
 var player=audio_pool[audio_index]
 audio_index=(audio_index+1)%audio_pool.size()
 player.stream=sounds[n]
 player.volume_db=-7 if n==3 else 0
 player.pitch_scale=1.08 if n==3 and audio_index%2 else 1.0
 player.play()

func quality(low):
 lightweight=low
 sun.shadow_enabled=not low
 get_viewport().scaling_3d_scale=.72 if low else 1.0
 get_tree().set_meta("low",low)
 refresh_status()

func refresh_status():
 status_line.text=("F2   Performance" if lightweight else "F2   Quality")+("     F3   Muted" if muted else "     F3   Sound")

func update_cam():
 var threat=null
 var nearest=5.5
 for e in foes:
  var gap=e.p.position.distance_to(hero.position)
  if gap<nearest:
   nearest=gap
   threat=e.p
 hero.visible=true
 cam.near=.08
 cam.far=112
 shoulder.follow(cam,hero,yaw,pitch,distance,get_physics_process_delta_time(),true,threat)

func effect(pos,r,col,duration=0.0):
 var ring=MeshInstance3D.new()
 var t=TorusMesh.new()
 t.inner_radius=r-.07
 t.outer_radius=r
 ring.mesh=t
 add_child(ring)
 ring.position=pos+Vector3.UP*.12
 var m=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.albedo_color=Color(col)
 ring.material_override=m
 if duration>0:
  return ring
 var tw=create_tween()
 tw.tween_property(ring,"scale",Vector3.ONE*.05,.28)
 tw.tween_callback(ring.queue_free)
 return ring
func cancel_warning(p):
 if markers.has(p):
  markers[p].queue_free()
  markers.erase(p)
func strike(dmg,reach):
 swing=.34
 combo+=1
 effect(hero.position+Vector3.UP*.7,reach,AURA[chosen])
 var nearest=reach
 var protected_boss=foes.size()>1
 for e in foes.duplicate():
  if e.boss and protected_boss: continue
  var d=hero.position.distance_to(e.p.position)
  if d>reach: continue
  if d<=nearest and d>.1:
   nearest=d
   hero.look_at(e.p.position)
  if e.boss and e.hp>0:
   dmg=roundi(dmg*(1.0-stage*.045))
  shoulder.impact(.58)
  e.hp-=dmg
  ult=mini(100,ult+15)
  for j in 6:
   var arc=part(self,e.p.position+Vector3(randf_range(-.5,.5),1+j*.48,0),Vector3(.055,.87,.055),AURA[chosen])
   arc.rotation.z=randf_range(-.8,.8)
   var tw=create_tween()
   tw.tween_property(arc,"scale",Vector3.ONE*.001,.24)
   tw.tween_callback(arc.queue_free)
  if e.hp<=0:
   cancel_warning(e.p)
   e.p.queue_free()
   foes.erase(e)
 if foes.is_empty():
  frontier=stage+1
  if hazard:
   hazard.queue_free()
   hazard=null
  state="won" if stage==7 or "--campaign" in OS.get_cmdline_user_args() else "play"
  message.text="Seal claimed   /   Enter for next region" if stage<7 else "Eclipse ended   /   Enter for new journey"
  bossbar.hide()
  if not testing:
   var save=FileAccess.open(file,FileAccess.WRITE)
   if save: save.store_string(str((stage+1)%8))
  if stage==7:
   for region in [0,4]: get_tree().set_meta("quest"+str(region),0)
func show_page():
 var img=Image.new()
 img.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://art/%02d.jpg"%page))
 book.texture=ImageTexture.create_from_image(img)
 caption.text="   %02d / 32     Left / Right   Browse      Esc   Close"%(page+1)
func _input(ev):
 if ev is InputEventKey and ev.pressed and not ev.echo:
  if state=="title" and ev.keycode==KEY_J and not gallery:
   get_tree().change_scene_to_file("res://journey.tscn")
   return
  if gallery:
   if ev.keycode in [KEY_ESCAPE,KEY_G,KEY_M]:
    gallery=false
    book.hide()
    caption.text=""
    state=previous
   elif ev.keycode in [KEY_LEFT,KEY_RIGHT]:
    page=posmod(page+(1 if ev.keycode==KEY_RIGHT else -1),32)
    show_page()
   return
  if ev.keycode in [KEY_G,KEY_M]:
   previous=state
   state="book"
   gallery=true
   page=28 if ev.keycode==KEY_M else 9
   book.show()
   show_page()
   return
 if gallery: return
 if ev is InputEventKey and ev.pressed and not ev.echo:
  if ev.keycode==KEY_F2: quality(not lightweight)
  if ev.keycode==KEY_F3:
   muted=not muted
   get_tree().set_meta("muted",muted)
   if muted:
    for player in audio_pool: player.stop()
   refresh_status()
 if ev.is_action_pressed("ui_cancel"):
  if state in ["title","paused","won","lost"]: get_tree().quit()
  else:
   state="paused"
   Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
   message.text="PAUSED    Enter to resume    Esc to exit"
  return
 if cinematic>0 and state=="play": return
 if state!="play":
  if ev is InputEventKey and ev.pressed and ev.keycode==KEY_ENTER:
   if state in ["won","lost"] or hp<=0:
    get_tree().reload_current_scene()
    return
   state="play"
   menu.hide()
   if not auto_run:
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    capture_grace=Time.get_ticks_msec()+150
  return
 var notice=shoulder.setting(ev)
 if notice:
  refresh_status()
  status_line.text+="    "+notice
  return
 if ev is InputEventMouseMotion:
  if auto_run or Time.get_ticks_msec()<capture_grace: return
  yaw=wrapf(yaw-ev.screen_relative.x*shoulder.sensitivity,-PI,PI)
  pitch=clampf(pitch+ev.screen_relative.y*shoulder.sensitivity,.065,.65)
 if ev is InputEventMouseButton and ev.pressed:
  if ev.button_index==MOUSE_BUTTON_WHEEL_UP: distance=maxf(2.8,distance-.45)
  if ev.button_index==MOUSE_BUTTON_WHEEL_DOWN: distance=minf(7,distance+.45)
 if ev is InputEventKey and ev.pressed and ev.keycode==KEY_C:
  pitch=.21
  yaw=0
  distance=3.0
  shoulder.tracking=false
 if swing>0 or roll>0: return
 if ev is InputEventMouseButton and ev.pressed and ev.button_index==1:
  strike(20 if combo%3!=2 else 32,2.65)
 if ev is InputEventKey and ev.pressed and not ev.echo:
  if ev.keycode>=KEY_1 and ev.keycode<=KEY_8:
   equip(ev.keycode-KEY_1)
  match ev.keycode:
   KEY_E: errand()
   KEY_F:
    if charge<=0:
     guard=.36
     charge=.85
   KEY_SPACE:
    if spirit>=18:
     spirit-=18
     cue(0)
     roll=.24
     dash=move_dir()
     if dash==Vector3.ZERO: dash=Vector3.BACK.rotated(Vector3.UP,yaw)
   KEY_Q:
    if spirit>=40:
     spirit-=40
     cast()
   KEY_R:
    if ult>=100:
     strike(115,9)
     ult=0
     hp=mini(100,hp+14)
func move_dir():
 return Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized().rotated(Vector3.UP,yaw)
func pose(bone,x,y=0.0):
 var index=rig.find_bone(bone)
 var rest=rig.get_bone_rest(index).basis
 rig.set_bone_pose_rotation(index,(Basis(Vector3.RIGHT,x)*Basis(Vector3.UP,y)*rest).get_rotation_quaternion())
func walk(p,moving):
 var a=sin(time*13)*.58 if moving else 0.0
 p.get_node("left").rotation.x=a
 p.get_node("right").rotation.x=-a
func _physics_process(dt):
 if state!="play": return
 if cinematic>0:
  cinematic=maxf(0,cinematic-dt)
  hero.visible=false
  var boss=foes.back().p
  var focus=boss.position+Vector3.UP*1.9
  var front=-boss.global_basis.z.normalized()
  cam.position=focus+front.rotated(Vector3.UP,(cinematic-.7)*.39)*(4.4+cinematic)+Vector3.UP*(cinematic-.8)
  cam.look_at(focus)
  boss.scale=Vector3.ONE*1.34*(1+.16*(1-cinematic/1.4))
  if cinematic==0: update_cam()
  return
 time+=dt
 swing=maxf(0,swing-dt)
 charge-=dt
 roll-=dt
 guard-=dt
 spirit=minf(100,spirit+dt*10)
 var v=move_dir()
 var running=Input.is_key_pressed(KEY_SHIFT) and swing<=0 and guard<=0
 pace=move_toward(pace,7.7 if running else 5.0,dt*16)
 if roll>0: v=dash*3
 var before=hero.position
 hero.position+=v*dt*(5 if roll>0 else pace)
 hero.position.x=clampf(hero.position.x,-3.85,3.85)
 if hero.position.z < -30.88 and stage<frontier and stage<7:
  travel(1)
  hp=100
 elif hero.position.z>10.88 and stage>0 and foes.is_empty():
  travel(-1)
 else:
  hero.position.z=clampf(hero.position.z,-30.88,10.88)
 if resident.visible:
  var away=hero.position-resident.position
  if away.length()<.85: hero.position=resident.position+(.85*away.normalized() if away.length()>.001 else Vector3.RIGHT*.85)
 var moved=minf(before.distance_to(hero.position),dt*8)
 if roll<=0 and moved>.001:
  var old_step=floori(stride/PI)
  stride+=moved*2.3
  if floori(stride/PI)!=old_step: cue(3)
 token.rotation.y=time*2
 if v.length()>.1 and swing<=0: hero.rotation.y=lerp_angle(hero.rotation.y,atan2(-v.x,-v.z),1-exp(-22*dt))
 ward-=dt
 var gait=sin(stride)*(.65 if running else .52) if moved>.001 else 0.0
 var cut=sin(swing*9.24)
 for side in ["Left","Right"]:
  var step=gait if side=="Left" else -gait
  pose(side+"Leg",step)
  pose(side+"Boot",-maxf(0,step)*.85)
  pose(side+"Arm",-step*.6 if side=="Left" else (.9 if guard>0 else .72*cut-step*.35))
 pose("Chest",-.52 if roll>0 else -.08,cut*1.2*(-1 if combo%2 else 1))
 walk(hero,v.length()>.1)
 pose("RightCuff",.35*cut,(-.85 if guard>0 else .8*cut))
 update_cam()
 message.text="Sentries left   "+str(foes.size()-1) if foes.size()>0 else "Seal claimed    /    Follow the road north"
 if resident.visible:
  var task=["E   Speak with the elder","E   Recover the gold charm by the right gate","E   Return to the elder for full charge","Charm returned"][quest]
  if quest>0 or hero.position.distance_to(resident.position)<2.2: task_label.text=task
  else: task_label.text="Visit the elder on the left"
 else: task_label.text=""
 for e in foes:
  var p=e.p
  var diff=hero.position-p.position
  var d=diff.length()
  if d<1.05:
   p.position=hero.position-(diff.normalized() if d>.001 else Vector3.BACK)*1.05
  p.position.x=clampf(p.position.x,-4,4)
  p.position.z=clampf(p.position.z,-29,10)
  if e.boss and foes.size()>1: continue
  if e.boss:
   bossbar.show()
   bossbar.size.x=390.0*e.hp/(240+20*stage)
   message.text=names_list[stage]+"   /   "+("AWAKENED   " if e.phase else "")+str(e.hp)+" HP"
   boss_attack(dt,e)
   if state=="play" and e.hp<=120+stage*10 and not e.phase:
    e.phase=true
    cancel_warning(p)
    e.wind=0
    e.wait=.6
    p.get_node("arm").rotation.x=0
    if d>.1: p.look_at(hero.position)
    cinematic=1.4
    cue(1)
    for k in 12:
     var angle=TAU*k/12
     part(p,Vector3(sin(angle)*1.22,1.55+cos(angle)*1.22,.46),Vector3(.13,.46,.12),paints[stage]).rotation.z=-angle
    return
    effect(p.position,4,"ff4961")
  if e.get("freeze",0)>0:
   e.freeze-=dt
   p.get_node("arm").rotation.x=0
   continue
  if d>10 and not e.boss and e.wind<=0: continue
  if d>.1: p.look_at(hero.position)
  e.wait-=dt
  var reach=3.5 if e.phase else 2.45
  walk(p,d>1.7 and e.wind<=0)
  if e.wind>0:
   e.wind-=dt
   p.get_node("arm").rotation.x=1.4*minf(1,e.wind*7)
   if markers.has(p): markers[p].position=p.position+Vector3.UP*.12
   message.text="INCOMING   /   F to parry"
   if e.wind<=0:
    cancel_warning(p)
    p.get_node("arm").rotation.x=0
    effect(p.position,reach,"ff4961")
    e.wait=.7-stage*.045
    if d<reach and roll<=0 and ward<=0:
     if guard>0:
      shoulder.impact(.75)
      cue(2)
      e.wait=2
      ult=mini(100,ult+40)
      effect(hero.position,2,"ffcc69")
     else:
      cue(1)
      shoulder.impact()
      hp=maxi(0,hp-(24 if e.boss else 14))
      if hp==0: state="lost"
  elif d>1.7:
   p.position+=diff.normalized()*dt*(3.9 if e.phase else 2.65)
  elif e.wait<=0:
   e.wind=.48 if e.phase else .75
   markers[p]=effect(p.position,reach,"ff4961",e.wind)
 var values=[hp,int(spirit),ult]
 for i in 3:
  bars[i].size.x=values[i]*1.92
  resources[i].text=str(values[i])
 hud.text=ROSTER[chosen]+"   /   "+("R   Ultimate" if ult>=100 else ARTS[chosen])
 seal.text=zones[stage]+"   /   M Map    G Art"
 if state!="play": message.text=("SEAL CLAIMED" if state=="won" else "FALLEN")+"   /   Enter to restart"
func boss_attack(dt,e):
 if stage==7 and e.hp<116 and not e.has("final"):
  e.final=true
  e.p.scale*=1.15
  for s in [-1,1]:
   part(e.p,Vector3(s*.66,1.9,0),Vector3(.19,1.65,.22),"984fde").rotation.z=-s*1.04
  timer=0
 if e.has("final"): message.text="SHION   /   TOTALITY    "+str(e.hp)+" HP"
 timer-=dt
 if timer<=0 and hazard==null:
  hazard=part(self,hero.position+Vector3.UP*.055,Vector3(3.5,.025,3.5),"ff4961",true)
  if stage%3==1: hazard.scale=Vector3(14,.025,2.6)
  if stage%3==2: hazard.scale=Vector3(2.5,.025,17)
  warned=.94 if not e.phase else .71
 if hazard!=null:
  warned-=dt
  var delta_pos=hero.position-hazard.position
  if stage==6 or e.has("final"): hero.position-=Vector3(delta_pos.x,0,delta_pos.z)*dt*.6
  if warned<=0:
   if Vector2(delta_pos.x/hazard.scale.x,delta_pos.z/hazard.scale.z).length()<.5 and roll<=0 and ward<=0:
    shoulder.impact()
    hp=maxi(0,hp-18)
    if hp==0: state="lost"
   effect(hazard.position,2,"ff4961")
   hazard.queue_free()
   hazard=null
   timer=.55 if e.has("final") else (1.15 if e.phase else 2.4)
func key(k,down=true):
 var ev=InputEventKey.new()
 ev.keycode=k
 ev.pressed=down
 Input.parse_input_event(ev)
 Input.flush_buffered_events()
func run_checks():
 key(KEY_M)
 assert(gallery and page==28)
 for i in 32:
  key(KEY_RIGHT)
  assert(book.texture.get_width()>100)
 key(KEY_ESCAPE)
 key(KEY_ENTER)
 assert(state=="play")
 key(KEY_W)
 for i in 30: _physics_process(1.0/60)
 key(KEY_W,false)
 assert(hero.position.z<5)
 key(KEY_SPACE)
 assert(roll>0)
 key(KEY_ESCAPE)
 var pos=hero.position
 _physics_process(.1)
 assert(hero.position==pos and state=="paused")
 key(KEY_ENTER)
 hero.position=Vector3(0,0,1)
 roll=0
 foes[0].wait=.6
 for tick in 70: _physics_process(.016)
 key(KEY_F)
 for tick in 18: _physics_process(.016)
 assert(ult==40 and hp==100)
 key(KEY_Q)
 assert(foes[0].hp==15)
 for i in 25: _physics_process(.016)
 var click=InputEventMouseButton.new()
 click.pressed=true
 click.button_index=MOUSE_BUTTON_LEFT
 _input(click)
 assert(foes.size()==2)
 strike(99,80)
 assert(foes.size()==1 and foes[0].hp==240)
 strike(120,80)
 _physics_process(.016)
 assert(foes[0].phase)
 hero.position=foes[0].p.position+Vector3.BACK
 for tick in 1000:
  if state=="lost": break
  _physics_process(.016)
 assert(state=="lost")
 print("Input, art, movement, parry, damage, phase and death checks passed")
 var tree=get_tree()
 tree.set_meta("restart",true)
 key(KEY_ENTER)
func campaign_check():
 key(KEY_ENTER)
 var click=InputEventMouseButton.new()
 click.button_index=1
 click.pressed=true
 for tick in 5400:
  if state!="play": break
  var d=hero.position.distance_to(foes[0].p.position)
  key(KEY_W,d>2.1 and hero.position.z>foes[0].p.position.z)
  if foes[0].wind>0 and foes[0].wind<.24: key(KEY_F)
  if ult==100 and d<8: key(KEY_R)
  elif d<5 and spirit>=40: key(KEY_Q)
  elif d<2.6: _input(click)
  _physics_process(1.0/60)
 key(KEY_W,false)
 print(stage," ",zones[stage]," ",state," HP ",hp)
 assert(state=="won")
 if stage==7:
  print("CAMPAIGN PASS")
  get_tree().quit()
 else: key(KEY_ENTER)

func road_check():
 key(KEY_ENTER)
 assert(rig.get_bone_count()==9 and body.skin!=null)
 var changed=0
 for i in body.mesh.get_surface_count():
  if body.get_surface_override_material(i): changed+=1
 assert(changed==3)
 for i in 8:
  key(KEY_1+i)
  assert(chosen==i)
  spirit=100
  key(KEY_Q)
  assert(swing>0 and spirit<100)
  swing=0
 key(KEY_1)
 for i in 8:
  for tick in 24: _physics_process(.016)
  assert(stage==i and foes.size()==3)
  if resident.visible:
   for pos in [resident.position,token.position,resident.position]:
    hero.position=Vector3(pos.x+1,0,pos.z)
    key(KEY_E)
   assert(quest==3 and ult==100)
  strike(999,100)
  strike(999,100)
  if i==7: break
  if i==1:
   hero.position=Vector3(0,0,10.87)
   key(KEY_S)
   _physics_process(.016)
   key(KEY_S,false)
   assert(stage==0 and foes.is_empty())
   key(KEY_W)
   _physics_process(.016)
   key(KEY_W,false)
   assert(stage==1 and foes.is_empty())
  hero.position=Vector3(0,0,-30.85)
  key(KEY_W)
  _physics_process(.016)
  key(KEY_W,false)
  assert(stage==i+1 and hero.position.z>10)
 assert(state=="won")
 print("ROAD PASS   8 powers, skin, materials, 2 errands, 7 transitions")
 get_tree().quit()

func photograph(tag):
 await RenderingServer.frame_post_draw
 var frame=get_viewport().get_texture().get_image()
 var path="user://"+tag+".png"
 if frame.save_png(path)!=OK: push_error("Could not save "+path)
 print(ProjectSettings.globalize_path(path),"   FPS ",Engine.get_frames_per_second())

func capture_run():
 if DisplayServer.get_name()=="headless":
  push_error("Capture needs a graphical display")
  get_tree().quit(1)
  return
 key(KEY_ENTER)
 await get_tree().create_timer(1).timeout
 await photograph("village")
 key(KEY_W)
 await get_tree().create_timer(.7).timeout
 key(KEY_W,false)
 key(KEY_Q)
 for i in 4:
  await get_tree().create_timer(.05).timeout
  await photograph("storm"+str(i))
 strike(999,100)
 hero.position=foes.back().p.position+Vector3.BACK*3
 strike(120,5)
 for i in 4:
  await get_tree().create_timer(.25).timeout
  await photograph("awakening"+str(i))
 get_tree().quit()


func controls_check():
 key(KEY_ENTER)
 key(KEY_SHIFT)
 key(KEY_W)
 for i in 30: _physics_process(1.0/60)
 key(KEY_W,false)
 key(KEY_SHIFT,false)
 assert(hero.position.z<3.6)
 for edge in [-3.85,3.85]:
  hero.position.x=edge
  for i in 72:
   yaw=TAU*i/72
   update_cam()
   assert(hero.visible and absf(cam.position.x)<4.3)
   assert(cam.position.distance_to(hero.position+Vector3.UP*1.48)>2.59)
 key(KEY_C)
 assert(yaw==0 and pitch==.21)
 var low=lightweight
 key(KEY_F2)
 assert(lightweight!=low and sun.shadow_enabled==low)
 key(KEY_F3)
 assert(muted)
 print("CONTROLS PASS")
 get_tree().quit()
func benchmark():
 if DisplayServer.get_name()=="headless":
  get_tree().quit(1)
  return
 key(KEY_ENTER)
 set_physics_process(false)
 for i in 12: await RenderingServer.frame_post_draw
 var start=Time.get_ticks_msec()
 for i in 60:
  yaw=.23*sin(i*.1)
  pitch=.21
  update_cam()
  await RenderingServer.frame_post_draw
 print("BENCH FPS ",60000.0/(Time.get_ticks_msec()-start)," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 get_tree().quit()
