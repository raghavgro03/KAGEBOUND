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
var tracery=[]
var lanterns=[]
var sigil
const ROCK=["25314a","4d3332","243e36","2a415c","512a3a","3b244e","443849","271d3e"]
const TRIM=["91adbf","efba68","8ca267","bae7ec","e2a66f","d9bddf","dbae58","936ab5"]
const PILLAR=["293043","653734","484430","476880","792538","492456","544035","332044"]

func arc(m,p,r,dye,width,flat=false,n=32):
	var prev=p+Vector3.RIGHT*r
	for k in range(1,n+1):
		var a=TAU*k/n
		var q=p+(Vector3.RIGHT*cos(a)+(Vector3.BACK if flat else Vector3.UP)*sin(a))*r
		m.stem(prev,q,width,width,dye,4)
		prev=q

func ornament(m,glow,p,s):
	var trim=TRIM[region]
	var tint=Hollow.GEMS[region]
	var up=Vector3.UP
	match region:
		0: # Layered raven feathers over the lintels.
			for k in 7:
				var base=p+Vector3(.045*s*k,.051*k,.02*k)
				var end=base+Vector3(s*(.85+.14*k),.63-.16*k,0)
				var mid=base.lerp(end,.46)
				m.quad(base,mid+up*.19,end,mid-up*.19,"18213a")
				glow.stem(base,end,.015,.003,tint,4)
			arc(glow,p,.116,tint,.026,false,12)
		1: # Suspended temple bells.
			m.stem(p+up*1.6,p+up*.25,.042,.042,"6b3932")
			m.stem(p-up*.3,p+up*.36,.37,.24,"aa6433",12)
			m.oval(p+up*.35,Vector3(.24,.16,.24),trim,9,4)
			m.stem(p-up*.38,p-up*.21,.466,.333,trim,12)
			glow.oval(p-up*.48,Vector3.ONE*.12,tint,8,4)
			arc(glow,p-up*.14,.356,tint,.019,true,12)
		2: # Bramble whorls.
			var root=p+up*1.22
			for k in 9:
				var q=p+Vector3(.41*sin(s*k),1.-.24*k,.17*cos(k))
				m.stem(root,q,.107,.082,"4f6541")
				m.stem(q,q+Vector3(.05-.47*sin(k),.22,.23),.116,.006,trim)
				if k%3==0: glow.oval(q-up*.09,Vector3(.1,.19,.1),tint,7,4)
				root=q
		3: # Frost pendants.
			for k in 5:
				var q=p+Vector3(s*(.22*k-.47),.93,0)
				var end=q+Vector3(.035*s, -1.5+.57*sin(k*2.32),.25)
				m.stem(q,end,.22,.006,["4282a2","c2e8ff","66c4d5"][k%3],5)
				glow.stem(end,end.lerp(q,.31),.004,.053,tint,5)
		4: # Fringed silk and lacquered lanterns.
			m.box(p+up*.85,Vector3(.046,1.6,.046),trim)
			glow.oval(p,Vector3(.34,.53,.34),"ff8050",10,7)
			for k in range(-2,3):
				m.stem(p+up*(.2*k),p+up*(.2*k+.034),.353-.04*abs(k),.356-.04*abs(k),"76302c")
				m.stem(p-up*.43,p+Vector3(.062*k,-.93,.034),.027,.014,"ce3627",5)
			for x in [-.49,.49]:
				var q=p+Vector3(x,.64,0)
				m.quad(q,q+Vector3(s*.31,0,0),q+Vector3(s*.25,-1.18,.13),q-up*1.46,"bd4843")
		5: # Wisteria.
			for k in 6:
				var q=p+Vector3(s*(.19*k-.39),.98,.19*cos(k))
				var n=4+k%4
				m.stem(q,q-up*(n*.23),.036,.019,"675377")
				for j in n:
					var blossom=q+Vector3(.072*sin(k+j),-j*.224,0)
					m.oval(blossom,Vector3.ONE*(.177-j*.014),["af6faa","be8fdb","a358a5"][j%3],6,4)
				glow.oval(q-up*(n*.23),Vector3.ONE*.078,tint,6,4)
		6: # Suspended lodestones.
			arc(glow,p,.52,tint,.026)
			m.stem(p-up*.58,p,.02,.29,trim,5)
			m.stem(p,p+up*.58,.29,.02,PILLAR[region],5)
			for k in 4:
				var a=PI*k*.5+.42
				m.oval(p+Vector3(.73*cos(a),.73*sin(a),0),Vector3.ONE*.136,trim,5,3)
		7: # Eclipsed sun.
			m.oval(p,Vector3(.516,.516,.14),"151224",16,6)
			arc(glow,p,.543,tint,.05)
			for k in 12:
				var a=TAU*k/12
				var d=Vector3(cos(a),sin(a),0)
				m.stem(p+d*.595,p+d*(.79+.16*(k%2)),.076,.003,trim,5)

func luminous(part,color,energy):
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled=true
	mat.emission=color
	mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_energy_multiplier=energy
	part.material_override=mat
	return mat

func inlay(m,key,tint):
	var gl=Art.new()
	for z in [-3,-14,-17,-24]:
		for side in [-1,1]:
			ornament(m,gl,Vector3(side*(1.95 if region!=0 else .53),3.36,z+.52),side)
	for side in [-1,1]:
		for z in [2,-6,-12,-19,-24]:
			var q=Vector3(2.14*side,0,z)
			m.stem(q,q+Vector3.UP*.83,.21,.17,PILLAR[region],8)
			m.stem(q+Vector3.UP*.79,q+Vector3.UP*.89,.25,.28,TRIM[region],8)
			gl.oval(q+Vector3.UP*1.08,Vector3(.145,.236,.145),tint,7,4)
		for z in range(-14,6):
			m.box(Vector3(1.64*side,.007,z),Vector3(.086,.011,.967),TRIM[region])
		for k in 10:
			var a=PI*k/5.
			var p=Vector3(1.38*cos(a),3.05+1.38*sin(a),-25.77)
			m.stem(p,p+Vector3(cos(a),sin(a),0)*.79,.177,.012,TRIM[region])
	arc(gl,Vector3(0,3.05,-25.77),1.36,tint,.043)
	for pos in SITES:
		for s in [-1,1]:
			ornament(m,gl,pos+Vector3(1.77*s,3.44,-2.82),s)
	for i in 3:
		var pattern=Art.new()
		var pos=SITES[i]+Vector3.UP*.023
		for r in [1.15,1.68]: arc(pattern,pos,r,"ffffff",.021,true,32)
		for k in 12:
			var a=TAU*k/12.
			var d=Vector3(sin(a),0,cos(a))
			var v=Vector3(d.z,0,-d.x)
			pattern.quad(pos+d*1.22,pos+d*1.42+v*.093,pos+d*1.59,pos+d*1.42-v*.093,"ffffff")
		var trail="DepthGlyph"+str(i)
		if i<2:
			var dir=sign(pos.x)
			for j in range(1,8):
				var q=Vector3(j*dir,.029,-9)
				for s in [-1,1]: pattern.stem(q,q+Vector3(-.21*dir,0,s*.18),.026,.026,"ffffff",4)
		else:
			for j in range(-19,-10):
				var q=Vector3(0,.029,j)
				for s in [-1,1]: pattern.stem(q,q+Vector3(s*.18,0,.233),.024,.024,"ffffff",4)
		if not Art.cache.has(trail): pattern.finish(trail)
		var path=Art.put(self,trail)
		var mat=luminous(path,Color(tint) if i<2 else Color("ffc669"),.75 if i<2 else .1)
		mat.albedo_color=Color(tint) if i<2 else Color("ffc669")
		tracery.append(mat)
	if not Art.cache.has(key+"Gleam"): gl.finish(key+"Gleam")
	sigil=luminous(Art.put(self,key+"Gleam"),Color.WHITE,1.45)


func furnish(id,where):
	region=id
	home=where
	global_position=where+Vector3.UP*34
	var tint=Hollow.GEMS[id]
	var key="Depths"+str(id)
	var stone=Color(ROCK[id])
	var cave=id in Hollow.CAVES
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
			m.box(p-Vector3.UP*.16,Vector3(1.01,.32,1.01),stone.lightened(rng.randf_range(.075,.166)))
			if cave: m.oval(p+Vector3.UP*6.7,Vector3(1.3,rng.randf_range(.8,1.8),1.3),stone.darkened(.31),6,4)
			else: m.box(p+Vector3.UP*5.65,Vector3(1.01,.33,1.01),stone.darkened(.25))
			for v in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
				if inside(x+v.x,z+v.z): continue
				var wall=CollisionShape3D.new()
				wall.shape=block
				wall.position=p+v*.86+Vector3.UP*2.9
				walls.add_child(wall)
				var b=p+v*.88
				if not cave:
					for j in 7:
						m.box(b+Vector3.UP*(.43+j*.84),Vector3(1.004,.829,1.004),stone.lightened(rng.randf_range(.015,.11)))
					for y in [.26,1.71,4.69]:
						m.box(b+Vector3.UP*y,Vector3(1.12,.106,1.12),TRIM[id])
					continue
				for y in 3:
					var shift=Vector3(v.z,0,-v.x)*rng.randf_range(-.2,.2)+v*rng.randf_range(0.,.19)
					m.oval(b+shift+Vector3.UP*(y*2.2+rng.randf_range(.57,1.13)),Vector3(rng.randf_range(.93,1.18),rng.randf_range(1.8,2.2),rng.randf_range(.97,1.18)),stone.lightened(rng.randf_range(0.,.089)),7,5)
				var h=rng.randf_range(.45,2.4)
				m.stem(b-v*.64+Vector3.UP*6,b-v*.7+Vector3.UP*(6-h),.38,.01,stone)
				for j in 3:
					var pebble=b-v*rng.randf_range(.95,1.39)+Vector3(v.z,0,-v.x)*rng.randf_range(-.41,.41)
					m.oval(pebble,Vector3.ONE*rng.randf_range(.06,.24),"50485a",5,3)
				if rng.randf()<.33:
					m.stem(b-v*.97,b-v*1.14+Vector3.UP*h*.58,.23,.01,tint,5)
	for z in [-3,-14,-17]:
		for side in [-1,1]:
			var p=Vector3(side*2.4,0,z)
			m.stem(p,p+Vector3.UP*5.4,.43,.33,PILLAR[id],8)
			for y in [.2,3.85,4.13]:
				m.box(p+Vector3.UP*y,Vector3(1,.17,1),TRIM[id])
			if z!=-17:
				m.oval(p+Vector3(-side*.47,1.94,0),Vector3(.19,.39,.19),"ffaf51",8,5)
				for h in [1.54,2.34]:
					m.box(p+Vector3(-side*.47,h,0),Vector3(.47,.09,.47),"30202c")
		m.box(Vector3(0,4.38,z),Vector3(5.8,.4,.85),PILLAR[id])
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
		var source=lamp(Vector3(0,3.17,z),Color(tint).lerp(Color("ffb266"),.54 if z in [-3,-15] else .06))
		lanterns.append(source)
	for x in [-5,5]: lamp(Vector3(x,2.7,-9),Color(tint))
	inlay(m,key,tint)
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
	l.light_energy=2.47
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
	tracery[i].albedo_color=Color("6bffbc")
	tracery[i].emission=Color("6bffbc")
	tracery[i].emission_energy_multiplier=2.
	if seals==3:
		tracery[2].emission_energy_multiplier=2.
		lanterns[3].light_color=Color("ffc05f")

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
	if sigil: sigil.emission_energy_multiplier=1.28+.24*sin(clock*1.72)
	for j in lanterns.size():
		lanterns[j].light_energy=2.65+.22*sin(clock*2.06+j)+.09*sin(9.16*clock+j*4.)
	for i in gems.size():
		gems[i].rotation.y=clock*1.4
		gems[i].position.y=1.52+.14*sin(clock*2+i)
