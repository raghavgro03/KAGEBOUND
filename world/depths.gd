extends Node3D
const Art=preload("res://world/realm_mesh.gd")
const Hollow=preload("res://world/hollows.gd")
const SITES=[Vector3(-10,0,-9),Vector3(10,0,-9),Vector3(0,0,-22)]
var home:Vector3
var palace=false
var region:int
var seals=0
var gate:Node3D
var gems=[]
var lights=[]
var clock=0.
var claimed=false

func furnish(id,where):
	region=id
	home=where
	global_position=where+Vector3.UP*34
	var tint=Hollow.GEMS[id]
	var key="Depths"+str(id)
	var rng=RandomNumberGenerator.new()
	rng.seed=441+id
	var walls=StaticBody3D.new()
	add_child(walls)
	var block=BoxShape3D.new()
	block.size=Vector3(1.22,5.8,1.22)
	var m=Art.new()
	# Cells form a cross with a narrow approach and two side chapels.
	for x in range(-14,15):
		for z in range(-27,8):
			if not inside(x,z): continue
			var p=Vector3(x,0,z)
			m.box(p-Vector3.UP*.16,Vector3(1.01,.32,1.01),["474357","49475a","504e60"][rng.randi_range(0,2)])
			m.oval(p+Vector3.UP*6.7,Vector3(1.3,rng.randf_range(.8,1.8),1.3),"252134",6,4)
			for v in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
				if inside(x+v.x,z+v.z): continue
				var wall=CollisionShape3D.new()
				wall.shape=block
				wall.position=p+v*.86+Vector3.UP*2.9
				walls.add_child(wall)
				var b=p+v*.88
				for y in 3:
					var shift=Vector3(v.z,0,-v.x)*rng.randf_range(-.2,.2)+v*rng.randf_range(0.,.19)
					m.oval(b+shift+Vector3.UP*(y*2.2+rng.randf_range(.57,1.13)),Vector3(rng.randf_range(.93,1.18),rng.randf_range(1.8,2.2),rng.randf_range(.97,1.18)),["373246","343246","474053"][rng.randi_range(0,2)],7,5)
				var h=rng.randf_range(.45,2.4)
				m.stem(b-v*.64+Vector3.UP*6,b-v*.7+Vector3.UP*(6-h),.38,.01,"413e51")
				for j in 3:
					var pebble=b-v*rng.randf_range(.95,1.39)+Vector3(v.z,0,-v.x)*rng.randf_range(-.41,.41)
					m.oval(pebble,Vector3.ONE*rng.randf_range(.06,.24),"50485a",5,3)
				if rng.randf()<.33:
					m.stem(b-v*.97,b-v*1.14+Vector3.UP*h*.58,.23,.01,tint,5)
	for z in [-3,-14,-17]:
		for side in [-1,1]:
			var p=Vector3(side*2.4,0,z)
			m.stem(p,p+Vector3.UP*5.4,.43,.33,"6c655d",8)
			for y in [.2,3.85,4.13]:
				m.box(p+Vector3.UP*y,Vector3(1,.17,1),"ba8955")
			if z!=-17:
				m.oval(p+Vector3(-side*.47,1.94,0),Vector3(.19,.39,.19),"ffaf51",8,5)
				for h in [1.54,2.34]:
					m.box(p+Vector3(-side*.47,h,0),Vector3(.47,.09,.47),"30202c")
		m.box(Vector3(0,4.38,z),Vector3(5.8,.4,.85),"675446")
	for p in SITES:
		m.stem(p,p+Vector3.UP*.7,1.,.66,"786659",8)
		m.stem(p+Vector3.UP*.67,p+Vector3.UP*.76,.7,.7,"efbe79",8)
		var crystal=MeshInstance3D.new()
		crystal.mesh=PrismMesh.new()
		crystal.mesh.size=Vector3(.58,.97,.58)
		crystal.position=p+Vector3.UP*1.5
		var mat=StandardMaterial3D.new()
		mat.emission_enabled=true
		mat.emission=Color(tint) if gems.size()<2 else Color("ffb143")
		crystal.material_override=mat
		add_child(crystal)
		gems.append(crystal)
		lights.append(lamp(p+Vector3.UP*2,mat.emission))
	for z in [3,-3,-9,-15,-20]:
		lamp(Vector3(0,3,z),Color("ffb266") if z!=-9 else Color(tint))
	for x in [-5,5]: lamp(Vector3(x,2.7,-9),Color(tint))
	if not Art.cache.has(key): m.finish(key)
	Art.put(self,key)
	var bars=Art.new()
	for i in range(-5,6):
		bars.stem(Vector3(.41*i,0,-15),Vector3(.41*i,4.4,-15),.106,.106,"b48751")
	if not Art.cache.has("SealBars"): bars.finish("SealBars")
	gate=Art.put(self,"SealBars")
	var floor_body=StaticBody3D.new()
	add_child(floor_body)
	var floor_shape=CollisionShape3D.new()
	floor_body.add_child(floor_shape)
	floor_shape.shape=BoxShape3D.new()
	floor_shape.shape.size=Vector3(30,.2,36)
	floor_shape.position=Vector3(0,-.1,-10)

func lamp(p,color):
	var l=OmniLight3D.new()
	l.position=p
	l.light_color=color
	l.light_energy=3.8
	l.omni_range=8.
	add_child(l)
	return l

func inside(x,z):
	return (absf(x)<=2 and z>=-18 and z<=6) or (absf(x)<=13 and absf(z+9)<=2) or (absf(x)<=5 and absf(z+22)<=4) or (absf(absf(x)-10)<=3 and absf(z+9)<=4)

func move_local(p,delta):
	var steps=maxi(1,ceili(delta.length()/.15))
	for n in steps:
		for v in [Vector3.RIGHT*delta.x/steps,Vector3.BACK*delta.z/steps]:
			var q=p+v
			if inside(q.x,q.z) and (q.z> -14.5 or seals==3):
				var free=true
				for altar in SITES:
					if q.distance_to(altar)<1.1: free=false
				if free: p=q
	return p

func light_seal(i):
	seals|=1<<i
	lights[i].light_color=Color("6bffbc")
	gems[i].material_override.emission=Color("6bffbc")
	gate.visible=seals!=3

func prompt(pos):
	var p=pos-global_position
	if p.z>4.6: return "E    Leave the depths"
	for i in 2:
		if p.distance_to(SITES[i])<2.5: return "Seal lit" if seals&(1<<i) else "E    Awaken the seal"
	if p.distance_to(SITES[2])<2.5: return "E    Face the guardian alone" if claimed else "E    Claim the vault"
	if seals==3: return "Vault open    •    Follow the gold lights north"
	return "Light both seals    •    "+("West  " if not seals&1 else "")+("East" if not seals&2 else "")

func use(game):
	var p=game.player.position-global_position
	if p.z>4.6:
		game.leave_room()
		return
	for i in 2:
		if p.distance_to(SITES[i])<2.5: light_seal(i)
	if seals!=3 or p.distance_to(SITES[2])>=2.5: return
	var token="depths"+str(region)
	var d=game.journey.data
	if claimed:
		var where=home
		var id=region
		game.leave_room()
		game.start_duel(id,where)
		return
	claimed=true
	if token in d.taken:
		game.notify("This vault has already been looted.")
		return
	d.taken.append(token)
	d.coins+=14
	d.crystal+=1
	game.notify("14 coins and a sky crystal"+game.journey.earn(50))

func _process(dt):
	clock+=dt
	for i in gems.size():
		gems[i].rotation.y=clock*1.4
		gems[i].position.y=1.52+.14*sin(clock*2+i)
