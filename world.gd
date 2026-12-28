extends Node3D
const Samurai=preload("res://samurai.gd")
const Scenery=preload("res://scenery.gd")
const Touch=preload("res://touch.gd")
var touch=false
var cam=Camera3D.new()
var ui=CanvasLayer.new()
var hero
var foes=[]
var yaw=0.0
var pitch=.21
var distance=3.9
var shake=0.0
var freeze_frame=0.0
var hurt=0.0
var anim_clock=0.0
var weather
var lens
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
 var mats=hero.get_meta("rig").mats
 mats.cloth.albedo_color=Color(SILK[i])
 mats.armor.albedo_color=Color(SILK[i]).darkened(.35)
 mats.trim.albedo_color=Color(AURA[i]).lerp(Color("c9974a"),.62)
 mats.hair.albedo_color=Color(HAIR[i])
 hero.scale=Vector3(1.22,1.07,1.14) if i in [2,5] else Vector3.ONE*1.04
 hero.get_meta("mane").visible=i in [1,4,6,7]
 hero.get_meta("crown").visible=i in [2,5,7]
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
  var m=Scenery.surface(col,.05,.82,3.0,.45).duplicate()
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
 var env=Scenery.environment(tint)
 cam.environment=env
 lens=CameraAttributesPractical.new()
 lens.dof_blur_far_distance=24
 lens.dof_blur_far_transition=30
 lens.dof_blur_amount=.06
 cam.attributes=lens
 add_child(cam)
 sun=DirectionalLight3D.new()
 add_child(sun)
 sun.rotation_degrees=Vector3(-19,-146,0)
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.shadow_enabled=true
 sun.shadow_blur=1.6
 sun.light_angular_distance=.6
 sun.directional_shadow_max_distance=42
 sun.light_color=Color("ffc58a")
 var fill=DirectionalLight3D.new()
 add_child(fill)
 fill.rotation_degrees=Vector3(-28,24,0)
 fill.light_color=Color("9fb4e8")
 fill.light_energy=.38
 fill.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
 weather=Scenery.leaves()
 add_child(weather)
 land=pivot(self,Vector3.ZERO)
 for region in 8:
  var root=pivot(land,Vector3(0,0,-41.76*region))
  landscape(root,region)
  batch(root)
  root.add_child(Scenery.terrain(region,paints[region]))
  root.add_child(Scenery.grass(region,1100))
 for layer in [[3,11.0,"4a4052",-62.0],[9,19.0,"6d5a73",-92.0]]:
  var range_mesh=Scenery.ridge(layer[0],6,layer[1],layer[2],layer[3])
  add_child(range_mesh)
  range_mesh.reparent(cam)
  range_mesh.top_level=true
  range_mesh.set_meta("depth",layer[3])
 resident=pivot(self,Vector3(-3,0,6))
 var elder=Samurai.build(resident,Samurai.palette("6a3430","48302a","b88d4c","c9c4bc"),"elder")
 resident.rotation.y=-PI*.65
 resident.set_meta("rig",elder)
 settle(elder)
 contact_shadow(resident)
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
 for i in 24:
  for j in range(-2,3):
   part(root,Vector3(j*1.86,.001,10-i*1.74),Vector3(1.83,.04,1.71),["8d8072","7b7069","988a78"].pick_random())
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
   tree(root,Vector3(x+side*.8,0,z),h+1.2,Color(tint).lerp(Color("b5552f"),.45).to_html(false))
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
   tree(root,Vector3(side*6.6,0,5-i*6),randf_range(4.2,5.4),["d9677f","e98b9b","f2b1ad"].pick_random())
  for z in [-6,-25]:
   part(root,Vector3(side*4.7,3,z),Vector3(.52,6,.52),"b83325")
 for z in [-6,-25]:
  for y in [4.5,5.8,6.2]:
   part(root,Vector3(0,y,z),Vector3(2*y+.9,.38,.53),"282337" if y>6 else "be3724")
 for i in 220:
  part(root,Vector3(randf_range(-6,6),.035,randf_range(-30,10)),Vector3(.1,.006,.06),"c97a6a").rotation.y=randf()*TAU
func prop(root,mesh,pos,size,mat=null):
 var p=MeshInstance3D.new()
 p.mesh=mesh
 p.material_override=mat
 root.add_child(p)
 p.position=pos
 p.scale=size
 return p
func tree(root,pos,h,color):
 var bark=Scenery.surface("4a3128",.06,.95,8.0,.6)
 var wood=Scenery.trunk()
 prop(root,wood,pos+Vector3.UP*h*.36,Vector3(.55,h*.72,.55),bark)
 for k in 5:
  var a=TAU*k/5+pos.z
  var reach=Vector3(cos(a),0,sin(a))*h*.24
  var limb=prop(root,wood,pos+Vector3.UP*h*.7+reach*.5,Vector3.ONE,bark)
  limb.basis=Basis(Quaternion(Vector3.UP,(reach+Vector3.UP*h*.2).normalized())).scaled_local(Vector3(.2,h*.36,.2))
  prop(root,Scenery.canopy(color),pos+Vector3.UP*(h*.8+randf_range(-.25,.45))+reach,Vector3.ONE*randf_range(1.9,2.7))
 prop(root,Scenery.canopy(color),pos+Vector3.UP*h,Vector3.ONE*3.0)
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

# Poses set before a skeleton's first frame are ignored, so apply one after it.
func settle(actor):
 await get_tree().process_frame
 if is_instance_valid(actor.skeleton): Samurai.animate(actor,{},1.0)
func fighter(pos,enemy):
 var p=pivot(self,pos)
 var mats
 if enemy:
  mats=Samurai.palette(Color(paints[stage]).darkened(.6).to_html(false),Color(paints[stage]).darkened(.45).to_html(false),"9a3b35")
 else:
  mats=Samurai.palette("20284a","141a30","c9974a")
 var actor=Samurai.build(p,mats)
 p.set_meta("rig",actor)
 var skeleton=actor.skeleton
 if enemy:
  Samurai.extra(skeleton,"head",Samurai.ornament(mats,"helmet"))
 else:
  rig=skeleton
  body=actor.body
  p.set_meta("mane",Samurai.extra(skeleton,"head",Samurai.ornament(mats,"mane")))
  p.set_meta("crown",Samurai.extra(skeleton,"head",Samurai.ornament(mats,"crescent")))
  Samurai.extra(skeleton,"chest",Samurai.ornament(mats,"cape"))
 settle(actor)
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
 touch=OS.has_feature("mobile") or "--touch" in args
 var help_bar=rect(24,656,1232,42,"100f20d9")
 label(42,665,"WASD   Move     Shift   Sprint     LMB   Slash     F   Parry     Space   Dodge     Q / R   Arts     1–8   Switch     E   Talk     M   Map     Esc   Pause",16)
 if touch:
  help_bar.hide()
  ui.get_child(ui.get_child_count()-1).hide()
 status_line=label(985,30,"",15)
 quality(get_tree().get_meta("low",touch or "Intel" in RenderingServer.get_video_adapter_name() or "--low" in args))
 if touch:
  status_line.hide()
  var controls=Touch.new()
  controls.world=self
  add_child(controls)
 menu=TextureRect.new()
 ui.add_child(menu)
 menu.texture=picture("res://title.jpg")
 menu.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 menu.size=Vector2(1280,720)
 var panel=ColorRect.new()
 menu.add_child(panel)
 panel.color=Color("171426")
 panel.position=Vector2(0,277)
 panel.size=Vector2(550,307)
 info=label(40,302,"K A G E B O U N D    /    "+str(stage)+" seals\n"+zones[stage]+"  -  "+names_list[stage]+"\n\n"+("Tap PLAY to start" if touch else "Enter   Play       G   Art       M   Map\nEsc   Exit"),22)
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
 Scenery.recolor(cam.environment,paints[stage])
 sun.light_energy=1.75 if stage in [0,3,6] else 1.35
 resident.visible=stage in [0,4]
 quest=get_tree().get_meta("quest"+str(stage),0)
 token.visible=resident.visible and quest==1
 timer=3
 if stage<frontier: return
 for i in 3:
  var p=fighter([Vector3(-1,0,0),Vector3(2,0,-10),Vector3(0,0,-22)][i],true)
  if i==2:
   p.scale*=1.34
   var actor=p.get_meta("rig")
   var style=["cape","banner","horns","cape","banner","crescent","mane","cape"][stage]
   Samurai.extra(actor.skeleton,"head" if style in ["horns","crescent","mane"] else "chest",Samurai.ornament(actor.mats,style))
   Samurai.extra(actor.skeleton,"head",Samurai.ornament(actor.mats,"horns" if stage%2 else "crescent"))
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
 var env=cam.environment
 env.ssao_enabled=not low
 env.glow_enabled=not low
 lens.dof_blur_far_enabled=not low
 get_viewport().msaa_3d=Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
 weather.amount=60 if low else 170
 for node in land.find_children("*","MultiMeshInstance3D",true,false):
  var data=node.multimesh
  if data.mesh is ArrayMesh and data.mesh.surface_get_material(0)==Scenery.wind_material():
   data.visible_instance_count=data.instance_count/3 if low and data.instance_count>300 else -1
 get_viewport().scaling_3d_scale=.72 if low else 1.0
 get_tree().set_meta("low",low)
 refresh_status()

func refresh_status():
 status_line.text=("F2   Performance" if lightweight else "F2   Quality")+("     F3   Muted" if muted else "     F3   Sound")

func update_cam():
 # Keep a useful orbit radius at the roadside by sliding along the road.
 var target=hero.position+Vector3.UP*1.48
 var right=Vector3(cos(yaw),0,-sin(yaw))*.34
 var offset=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance+right
 offset.x=clampf(offset.x,-4.28-target.x,4.28-target.x)
 if offset.length()<2.62:
  offset.y=sqrt(maxf(0,2.62*2.62-offset.x*offset.x-offset.z*offset.z))
 cam.position=target+offset
 cam.h_offset=randf_range(-1,1)*shake*.09
 cam.v_offset=randf_range(-1,1)*shake*.09
 hero.visible=true
 cam.near=.08
 cam.far=240
 cam.fov=56
 cam.look_at(target+right)
 weather.position=Vector3(0,5,hero.position.z-6)
 for node in cam.get_children():
  if node.has_meta("depth"): node.global_position=Vector3(0,0,cam.global_position.z+node.get_meta("depth"))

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
func impact(pos,color,power):
 var p=Scenery.sparks(color)
 add_child(p)
 p.position=pos
 p.emitting=true
 get_tree().create_timer(.7).timeout.connect(p.queue_free)
 shake=maxf(shake,power)
 if DisplayServer.get_name()!="headless" and not testing and "--campaign" not in OS.get_cmdline_user_args(): freeze_frame=maxf(freeze_frame,.035+power*.06)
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
  e.hp-=dmg
  ult=mini(100,ult+15)
  e.p.set_meta("hit",.3)
  impact(e.p.position+Vector3(0,1.35,0),"ffd9a0" if dmg<30 else AURA[chosen],.45 if dmg<30 else .9)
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
# Exported builds hold imported textures; a fresh checkout has only the JPGs.
func picture(path):
 if ResourceLoader.exists(path): return load(path)
 var img=Image.new()
 img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))
 return ImageTexture.create_from_image(img)
func show_page():
 book.texture=picture("res://art/%02d.jpg"%page)
 caption.text="   %02d / 32"%(page+1) if touch else "   %02d / 32     Left / Right   Browse      Esc   Close"%(page+1)
func _input(ev):
 if ev is InputEventKey and ev.pressed and not ev.echo:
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
   message.text="PAUSED    "+("Tap PLAY to resume" if touch else "Enter to resume    Esc to exit")
  return
 if cinematic>0 and state=="play": return
 if state!="play":
  if ev is InputEventKey and ev.pressed and ev.keycode==KEY_ENTER:
   if state in ["won","lost"] or hp<=0:
    get_tree().reload_current_scene()
    return
   state="play"
   menu.hide()
   if not auto_run and not touch:
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    capture_grace=Time.get_ticks_msec()+150
  return
 if ev is InputEventMouseMotion:
  if auto_run or Time.get_ticks_msec()<capture_grace: return
  yaw=wrapf(yaw-ev.screen_relative.x*.0026,-PI,PI)
  pitch=clampf(pitch+ev.screen_relative.y*.0026,.065,.65)
 if ev is InputEventMouseButton and ev.pressed:
  if ev.button_index==MOUSE_BUTTON_WHEEL_UP: distance=maxf(2.9,distance-.45)
  if ev.button_index==MOUSE_BUTTON_WHEEL_DOWN: distance=minf(6.2,distance+.45)
 if ev is InputEventKey and ev.pressed and ev.keycode==KEY_C:
  pitch=.21
  yaw=0
  distance=3.9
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
func _physics_process(dt):
 if state!="play": return
 if freeze_frame>0:
  freeze_frame-=dt
  update_cam()
  return
 shake=move_toward(shake,0.0,dt*4)
 hurt-=dt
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
 if resident.visible: Samurai.animate(resident.get_meta("rig"),{"clock":time},dt)
 if v.length()>.1 and swing<=0: hero.rotation.y=lerp_angle(hero.rotation.y,atan2(-v.x,-v.z),1-exp(-22*dt))
 ward-=dt
 Samurai.animate(hero.get_meta("rig"),{"clock":time,"stride":stride,"move":1.0 if moved>.001 else 0.0,"run":clampf((pace-5.0)/2.7,0,1),"phase":1.0-swing/.34 if swing>0 else -1.0,"combo":posmod(combo-1,3),"guard":guard>0,"hit":hurt,"roll":roll},dt)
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
    if d>.1: p.look_at(hero.position)
    cinematic=1.4
    cue(1)
    impact(p.position+Vector3.UP*1.6,"ff6a3c",1.0)
    return
    effect(p.position,4,"ff4961")
  var hit=p.get_meta("hit",0.0)-dt
  p.set_meta("hit",hit)
  if e.get("freeze",0)>0:
   e.freeze-=dt
   continue
  if d>10 and not e.boss and e.wind<=0:
   Samurai.animate(p.get_meta("rig"),{"clock":time+p.position.x},dt)
   continue
  if d>.1: p.look_at(hero.position)
  e.wait-=dt
  var reach=3.5 if e.phase else 2.45
  var walking=d>1.7 and e.wind<=0
  var steps=p.get_meta("stride",0.0)+(dt*7.0 if walking else 0.0)
  p.set_meta("stride",steps)
  Samurai.animate(p.get_meta("rig"),{"clock":time+p.position.x,"stride":steps,"move":1.0 if walking else 0.0,"phase":1.0-p.get_meta("slash",0.0)/.34 if p.get_meta("slash",0.0)>0 else -1.0,"combo":2,"windup":clampf(1.25-e.wind*1.4,0,1) if e.wind>0 else 0.0,"hit":hit},dt)
  p.set_meta("slash",p.get_meta("slash",0.0)-dt)
  if e.wind>0:
   e.wind-=dt
   if markers.has(p): markers[p].position=p.position+Vector3.UP*.12
   message.text="INCOMING   /   "+("PARRY!" if touch else "F to parry")
   if e.wind<=0:
    cancel_warning(p)
    p.set_meta("slash",.2)
    effect(p.position,reach,"ff4961")
    e.wait=.7-stage*.045
    if d<reach and roll<=0 and ward<=0:
     if guard>0:
      cue(2)
      e.wait=2
      ult=mini(100,ult+40)
      effect(hero.position,2,"ffcc69")
      impact(hero.position.lerp(p.position,.4)+Vector3.UP*1.4,"ffc45a",1.0)
     else:
      cue(1)
      hurt=.3
      impact(hero.position+Vector3.UP*1.25,"ff5a48",.8)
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
  var actor=e.p.get_meta("rig")
  Samurai.extra(actor.skeleton,"chest",Samurai.ornament(actor.mats,"banner"))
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
 assert(rig.get_bone_count()==16 and body.skin!=null and body.mesh.get_surface_count()>=7)
 var cloth=hero.get_meta("rig").mats.cloth
 key(KEY_2)
 var second=cloth.albedo_color
 key(KEY_1)
 assert(cloth.albedo_color!=second)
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
