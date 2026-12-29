extends NavigationRegion3D

var points = []
var palette = {}
var terrain: Material
var pavilion: Node3D
var rng = RandomNumberGenerator.new()
var index: int

func material(hex):
	if not palette.has(hex):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 0.88
		palette[hex] = m
	return palette[hex]

func solid(p, size):
	var body = StaticBody3D.new()
	add_child(body)
	body.position = p
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)

func block(p, size, color, collide=false, taper=-1.0):
	var node = MeshInstance3D.new()
	if taper < 0:
		node.mesh = BoxMesh.new()
		node.mesh.size = size
	else:
		node.mesh = CylinderMesh.new()
		node.mesh.radial_segments = 8
		node.mesh.top_radius = taper
		node.mesh.bottom_radius = 0.5
		node.mesh.height = 1
		node.scale = size
	node.material_override = material(color)
	add_child(node)
	node.position = p
	if collide:
		solid(p,size)
	return node

func marker(kind, title, p):
	var point = Marker3D.new()
	add_child(point)
	points.append(point)
	point.position = p
	point.set_meta("kind",kind)
	point.set_meta("title",title)
	point.set_meta("region",index)
	point.add_to_group("kage_"+kind)
	var label = Label3D.new()
	label.text = title
	label.position.y = 2.5
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end = 9 if kind in ["npc","herb","chest"] else 18
	label.pixel_size = .0058
	label.visibility_range_begin=2.65
	point.add_child(label)
	return point

func gate(z):
	for x in [-3,3]:
		block(Vector3(x,2.6,z),Vector3(.46,5.2,.46),"b83223",true,.45)
		block(Vector3(x,.45,z),Vector3(.65,.9,.65),"333043")
	for y in [4,5]:
		block(Vector3(0,y,z),Vector3(y*1.8,.32,.45),"c13b21")
	block(Vector3(0,5.3,z),Vector3(9.6,.34,.72),"282438")
	block(Vector3(0,4.5,z),Vector3(.8,1,.5),"dfab53")

func house(x,z,angle=0.0,height=0):
	var model = pavilion.duplicate()
	add_child(model)
	model.set_meta("pavilion",true)
	model.position = Vector3(x,height,z)
	model.rotation.y = angle
	solid(Vector3(x,height+1.5,z),Vector3(5,3,6) if angle else Vector3(6,3,5))

func tree(x,z,tint):
	var h = rng.randf_range(4,8)
	block(Vector3(x,h/2,z),Vector3(.8,h,.8),"483140",true,.29)
	for offset in [Vector3(-1,0,0),Vector3(1,.5,.5),Vector3(0,1.8,-.5)]:
		block(Vector3(x,h,z)+offset,Vector3(4,2.4,4),tint,false,.21)

func build(id, tint, _boss):
	index = id
	rng.seed = 721+id
	for span in [[-31,18],[12,56]]:
		var ground = block(Vector3(0,-1,span[0]),Vector3(80,2,span[1]),"617050",true)
		if terrain:
			ground.material_override = terrain
	block(Vector3(0,-.65,-19),Vector3(80,.2,6),"468a99")
	block(Vector3(0,.02,9),Vector3(5,.04,62),"bba084")
	block(Vector3(0,.02,-31),Vector3(5,.04,18),"bba084")
	block(Vector3(0,.025,0),Vector3(80,.05,5),"bba084")
	block(Vector3(0,-.22,-19),Vector3(6,.5,6),"965235",true)
	for x in [-3,3]:
		block(Vector3(x,.55,-19),Vector3(.2,1.1,6),"bd3924",true)
		for z in [-22,-19,-16]:
			block(Vector3(x,.7,z),Vector3(.36,1.4,.36),"592734")
	# Low banks stop the walker from falling into the water.
	for x in [-21.5,21.5]:
		for z in [-22,-16]:
			block(Vector3(x,.3,z),Vector3(37,.6,.45),"66716a",true)
	gate(-11)
	marker("shrine","Way shrine",Vector3(3,0,-11))

	for i in 54:
		var x = rng.randf_range(7,37)*(1 if rng.randf()>.5 else -1)
		var z = rng.randf_range(-37,37)
		if index==8 and abs(x)<15 and z< -22: continue
		if abs(z)<5 or abs(z+19)<5 or (abs(x)<24 and z>-16 and z<23):
			continue
		if index==2:
			block(Vector3(x,6,z),Vector3(.35,12,.35),"77a24a",true,.44)
			for y in [3,6,9]:
				block(Vector3(x,y,z),Vector3(.46,.2,.46),"36462c")
		else:
			tree(x,z,tint)
	foothills()
	perimeter()
	details(tint)
	landmarks(tint)
	preload("res://world/hearth.gd").mark(self)
	preload("res://world/hollows.gd").outside(self)
	preload("res://world/realm.gd").populate(self)
	navigation_mesh = NavigationMesh.new()
	navigation_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navigation_mesh.agent_radius = .5
	navigation_mesh.agent_height = 1.75
	navigation_mesh.agent_max_climb = .25
	bake_navigation_mesh(true)

func details(tint):
	if index == 8:
		for side in [-1,1]:
			for z in [-9,7,16]:
				house(side*11,z,side*PI/-2)
			for z in [-6,5,13,21]:
				tree(side*6,z,tint)
			for z in range(-14,23,6):
				block(Vector3(side*4,1,z),Vector3(.15,2,.15),"543443")
				block(Vector3(side*4,2,z),Vector3(.63,.9,.63),"ff983e",false,.5)
	if index == 0:
		forest_path()
		gate(19)
		for side in [-1,1]:
			for z in range(-12,24,5):
				tree(side*6,z,tint)
		house(-15,11)
		for i in 16:
			block(Vector3(-10+i*.23,1+sin(i),6+i*.7),Vector3(.22,.32,.22),"92fbfc",false,.3)
		block(Vector3(18,5,-24),Vector3(10,10,4),"4c4457",true,.36)
		block(Vector3(18,4.6,-21.7),Vector3(6,10,1),"8cdae7",true)
		for x in [13,21]:
			block(Vector3(x,3,12),Vector3(4,6,16),"393043",true)
		block(Vector3(17,6,12),Vector3(13,3,17),"4a4055",true)
		block(Vector3(17,2,20),Vector3(5,5,1),"393043",true)

func villager(role,title,x,z):
	var point = marker("npc",title,Vector3(x,0,z))
	point.set_meta("role",role)
	point.set_meta("home",point.position)
	var pawn = block(Vector3.ZERO,Vector3(.85,1.7,.85),"355277",false,.26)
	pawn.reparent(point,false)
	pawn.position.y = .85
	var hat = block(Vector3.ZERO,Vector3(1.35,.48,1.35),"deaa58",false,.02)
	hat.reparent(point,false)
	hat.position.y = 1.85

func landmarks(tint):
	for side in [-1,1]:
		for z in [-33,32]:
			var h = rng.randf_range(13,26)
			block(Vector3(side*31,h/2,z),Vector3(17,h,16),"535364",true,.08)
			block(Vector3(side*31,h*.94,z),Vector3(6,h*.26,6),"eee0ce",false,0)
		# Stone lanterns mark the shrine road.
		block(Vector3(side*3,.75,-9),Vector3(.45,1.5,.45),"404253",true)
		block(Vector3(side*3,1.6,-9),Vector3(.7,.6,.7),"ffbf62")
		block(Vector3(side*3,2.1,-9),Vector3(1.2,.4,1.2),"293043",false,.08)
	var herb = marker("herb","Moon herbs",Vector3(9,0,2))
	block(Vector3(9,.4,2),Vector3(.8,.8,.8),"81e692",false,.08).reparent(herb)
	var chest = Vector3(17,0,17) if index==0 else Vector3(-9,0,-3)
	if index in [1,7]:
		dungeon("Bell crypt" if index==1 else "Eclipse vault")
		chest = Vector3(-10,0,20)
	var loot = marker("chest","Iron cache" if index!=0 else "Hidden cave",chest)
	var cache = block(chest+Vector3.UP*.4,Vector3(1.4,.8,.8),"814021")
	cache.reparent(loot)
	block(chest+Vector3.UP*.73,Vector3(1.46,.15,.86),"efb74c").reparent(loot)
	if index==8:
		villager("elder","Genzo • Elder",-3,4)
		villager("merchant","Ume • Merchant",4,7)
		villager("smith","Tetsu • Smith",-4,14)
		villager("healer","Rin • Healer",4,15)
		villager("scout","Tomoe • Scout",-4,-6)
		return
	# Open-front sanctums preserve the north-south through route.
	for x in [-6,6]:
		for z in [-26,-31,-36]:
			block(Vector3(x,3,z),Vector3(.85,6,.85),tint,true,.42)
		block(Vector3(x,2,-31),Vector3(.5,4,8),"42324e",true)
	for level in 3:
		block(Vector3(0,6+level*.6,-31),Vector3(16-level*3,.62,14-level*3),"372c43")
	block(Vector3(0,.05,-31),Vector3(6,.1,6),tint,false,.5)
	match index:
		1:
			house(13,10)
			block(Vector3(0,4,-31),Vector3(3,3,3),"bb874a",false,.32)
			block(Vector3(0,2.6,-31),Vector3(3.4,.35,3.4),"f3be67",false,.5)
			marker("place","Riverbend",Vector3(12,0,5))
			house(21,10)
			villager("healer","Riverbend herbalist",14,5)
		2:
			for i in 6:
				block(Vector3(13+i*2,.06,12+sin(i)*3),Vector3(6,.12,5),"a3bb40",false,.5)
		3:
			for x in [-12,12]:
				for z in range(6,23,4):
					var mirror = block(Vector3(x,5,z),Vector3(2,10,3),"acdfff",true)
					mirror.material_override.metallic = .55
					mirror.material_override.roughness = .12
		4:
			marker("place","Pinewatch",Vector3(10,0,3))
			for x in [-12,12]:
				for z in [9,18]:
					house(x,z)
					block(Vector3(x*.55,5,z),Vector3(1,.9,1),"ff5333",false,.44)
			villager("merchant","Pinewatch trader",7,5)
		5:
			for i in 14:
				var x = rng.randf_range(10,22)
				tree(x,10+i,tint)
				block(Vector3(x,4,8+i),Vector3(.5,6,.5),"bc78da",false,.2)
		6:
			for i in 7:
				var p = Vector3(-18+i*6,10+sin(i)*4,15)
				block(p,Vector3(6,5,6),"827369",false,.83)
				block(p+Vector3.UP*5,Vector3(2,5,2),"e7ce92")
		7:
			for x in [11,20]:
				for i in 4:
					house(x,12,0,i*4)
			var eclipse = block(Vector3(0,17,-32),Vector3(13,1,13),"241733",false,.5)
			eclipse.rotation.x = PI/2

func dungeon(title):
	# The two partitions leave alternating openings, leading to a rear vault.
	marker("place",title,Vector3(-15,0,4))
	for x in [-23,-7]:
		block(Vector3(x,2,13),Vector3(1,4,18),"474052",true)
	for wall in [[-20,4,6],[-10,4,6],[-17,10,12],[-13,16,12],[-15,22,16]]:
		block(Vector3(wall[0],2,wall[1]),Vector3(wall[2],4,1),"504258",true)
	block(Vector3(-15,4.5,13),Vector3(18,1,20),"292738",true)
	for pos in [Vector3(-9,1,8),Vector3(-21,1,15),Vector3(-10,1,20)]:
		var light = OmniLight3D.new()
		add_child(light)
		light.position = pos
		light.light_color = Color("ffbd78")
		light.omni_range = 6
		block(pos,Vector3(.45,.9,.45),"ffbd78",false,.4)


func foothills():
	# Tessellated low ridges outside the road, with matching walkable surfaces.
	for side in [-1,1]:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 12:
			for j in 6:
				for corner in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
					var u = (i+corner.x)/12.0
					var v = (j+corner.y)/6.0
					var h = sin(u*PI)*sin(v*PI)*(2.55+.65*sin(10*u+index)+.4*cos(index+v*6))
					var p = Vector3((9+24*u)*side,h,25+12*(v if side>0 else 1-v))
					st.set_uv(Vector2(p.x,p.z)/4)
					st.add_vertex(p)
		st.generate_normals()
		var ridge = MeshInstance3D.new()
		add_child(ridge)
		ridge.mesh = st.commit()
		ridge.material_override = terrain if terrain else material("788054")
		ridge.create_trimesh_collision()
		var shape = ridge.get_child(0).get_child(0).shape
		shape.backface_collision = true

func forest_path():
	for i in 13:
		var p = Vector3(17+sin(i*.6)*.8,.04,2+i*1.2)
		block(p,Vector3(2.8,.08,1.28),"877888",false,.48)
	for i in 8:
		var x = 15+i*.55
		block(Vector3(x,.15,-20.6+sin(i)),Vector3(.6,1,.7),"c3eeff",false,.18)
	for x in [15.4,18.6]:
		for z in [6,13]:
			var crystal = block(Vector3(x,.7,z),Vector3(.65,1.8,.65),"63dee1",false,.03)
			crystal.rotation.z = (x-17)*.25
			var glow = OmniLight3D.new()
			add_child(glow)
			glow.position = Vector3(x,1.6,z)
			glow.light_color = Color("73deff")
			glow.omni_range = 4
	for i in 9:
		var p = Vector3(-6-i*1.2,.035,1+i*.8)
		block(p,Vector3(2.4,.07,1.6),"a59580",false,.5)

func perimeter():
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		if abs(position.dot(axis))<40:
			continue
		var outward = axis*sign(position.dot(axis))
		var along = Vector3(outward.z,0,outward.x)
		solid(outward*40+Vector3.UP*2,axis+Vector3.UP*6+along.abs()*80)
		for i in 17:
			var h = rng.randf_range(6,19)
			block(outward*43+along*(i-8)*5+Vector3.UP*(h*.5-1),Vector3(9,h,9),"575066",false,.13)
