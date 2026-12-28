extends NavigationRegion3D

var scenery = preload("res://world/scenery.gd").new()
var surfaces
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
		if hex in ["617050","947355","788054","468a99"]:
			scenery.weather(m)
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
	label.visibility_range_end = 18
	label.pixel_size = 0.009
	point.add_child(label)
	return point

func gate(z):
	scenery.put("Torii",Vector3(0,0,z))
	for x in [-3,3]:
		solid(Vector3(x,2.6,z),Vector3(.46,5.2,.46))

func house(x,z,angle=0.0,height=0):
	scenery.home(Vector3(x,height,z),angle)
	solid(Vector3(x,height+1.5,z),Vector3(5,3,6) if angle else Vector3(6,3,5))

func tree(x,z,_tint):
	var h = rng.randf_range(4,8)
	solid(Vector3(x,h/2,z),Vector3(.8,h,.8))
	scenery.plant(Vector3(x,0,z),h)

func build(id, tint, boss, bake_now := true):
	index = id
	if not terrain and surfaces:
		terrain = surfaces.get("terrain")
	scenery.prepare()
	scenery.surfaces = surfaces
	scenery.hue = Color(tint)
	var soil = ["434433","777044","58683a","c0dae6","765d47","594d62","aa955b","494254","748346"]
	var wear = ["75614e","b18764","847843","93b1c8","86574a","896985","b9a17c","665165","a27a58"]
	material("617050").albedo_color = Color(soil[id])
	var road = material("947355")
	road.albedo_color = Color(wear[id])
	road.roughness = .28 if id in [0,2,3,4] else .84
	add_child(scenery)
	rng.seed = 721+id
	for span in [[-31,18],[12,56]]:
		var ground = block(Vector3(0,-1,span[0]),Vector3(80,2,span[1]),"617050",true)
		if terrain:
			ground.material_override = terrain
	var river = block(Vector3(0,-.65,-19),Vector3(80,.2,6),"468a99")
	river.material_override.roughness = .17
	if surfaces and surfaces.get("water"):
		var plane = PlaneMesh.new()
		plane.size = Vector2(80,6)
		plane.subdivide_width = 120
		plane.subdivide_depth = 12
		river.mesh = plane
		river.position.y = -.55
		river.material_override = surfaces.water
	block(Vector3(0,.02,12),Vector3(5,.04,56),"947355")
	block(Vector3(0,.02,-31),Vector3(5,.04,18),"947355")
	block(Vector3(0,.025,0),Vector3(80,.05,5),"947355")
	scenery.put("Deck",Vector3(0,0,-19))
	solid(Vector3(0,-.22,-19),Vector3(6,.5,6))
	for x in [-3,3]:
		solid(Vector3(x,.55,-19),Vector3(.2,1.1,6))
	for x in [-21.5,21.5]:
		for z in [-22,-16]:
			solid(Vector3(x,.3,z),Vector3(37,.6,.45))
			for j in 20:
				scenery.put("Crag",Vector3(sign(x)*(4+j*1.84),-.13,z),Vector3(1.2,1.1,1),j*2.4)
	for i in range(-38,40,4):
		if abs(i+19)>4 and abs(i)>2:
			scenery.put("Track",Vector3(0,.044,i),Vector3.ONE,0,scenery.hue)
		scenery.put("Track",Vector3(i,.055,0),Vector3.ONE,PI/2,scenery.hue)
		for side in [-1,1]:
			if abs(i+19)>4 and abs(i)>3:
				for j in 4:
					scenery.put("Sedge",Vector3(side*(3.22+.4*sin(i+j)),0,i+j),Vector3.ONE,0,Color("697f49"))
	gate(-11)
	marker("shrine","Way shrine",Vector3(3,0,-11))
	marker("boss",boss,Vector3(0,0,-31))
	marker("enemy","Lost ronin",Vector3(-4,0,-26))
	for i in 54:
		var x = rng.randf_range(7,37)*(1 if rng.randf()>.5 else -1)
		var z = rng.randf_range(-37,37)
		if abs(z)<5 or abs(z+19)<5 or (abs(x)<24 and z>-16 and z<23):
			continue
		if index==2:
			solid(Vector3(x,6,z),Vector3(.35,12,.35))
			scenery.put("Bamboo",Vector3(x,0,z),Vector3.ONE,x)
		else:
			tree(x,z,tint)
	foothills()
	perimeter()
	details(tint)
	landmarks(tint)
	scenery.regional(id,false)
	scenery.flush()
	navigation_mesh = NavigationMesh.new()
	navigation_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navigation_mesh.agent_radius = .5
	navigation_mesh.agent_height = 1.75
	navigation_mesh.agent_max_climb = .25
	if bake_now:
		bake_navigation_mesh(true)

# Keep server resources registered. StaticBody3D's default REMOVE mode
# takes its shapes out of physics when its inherited process mode is disabled.
func set_active(active: bool, taken: Array = []):
	enabled = active
	process_mode = PROCESS_MODE_INHERIT if active else PROCESS_MODE_DISABLED
	visible = active
	if active and not is_baking() and navigation_mesh.get_polygon_count()==0:
		bake_navigation_mesh(true)
	for point in points:
		var kind = point.get_meta("kind")
		var group = "kage_"+kind
		if not active:
			point.remove_from_group(group)
			continue
		if not point.is_in_group(group):
			point.add_to_group(group)
		if point.has_meta("home"):
			point.position = point.get_meta("home")
		if kind in ["chest","herb"]:
			point.visible = kind+str(index) not in taken

func details(tint):
	if index == 8:
		for side in [-1,1]:
			for z in [-9,7,16]:
				house(side*11,z,side*PI/-2)
			for z in [-6,5,13,21]:
				tree(side*6,z,tint)
			for z in [-14,-8,-4,11,17,22]:
				scenery.put("Lamp",Vector3(side*4,0,z))
	if index == 0:
		forest_path()
		gate(19)
		for side in [-1,1]:
			for z in range(-12,24,5):
				tree(side*6,z,tint)
		house(-15,11)
		for i in 16:
			block(Vector3(-10+i*.23,1+sin(i),6+i*.7),Vector3(.22,.32,.22),"92fbfc",false,.3)
		solid(Vector3(18,5,-24),Vector3(10,10,4))
		solid(Vector3(18,4.6,-21.7),Vector3(6,10,1))
		scenery.put("Falls",Vector3(18,-.45,-21.35))
		for j in 5:
			scenery.put("Crag",Vector3(18,1+j*1.8,-24.5),Vector3(6.1,3.5,2.6),j*PI)
		scenery.put("Crag",Vector3(18,9.21,-24.8),Vector3(5,2.65,3))
		for x in [14,22]:
			for j in 4:
				scenery.put("Crag",Vector3(x,1+j*2,-22),Vector3(1.8,3,2.2),j)
		for x in [13,21]:
			for j in 7:
				scenery.put("Crag",Vector3(x,1.7,4.9+2.3*j),Vector3(1.95,5,1.6),j*PI)
				scenery.put("Crag",Vector3(x,6.7,4.9+2.3*j),Vector3(3.8,2.2,1.8),j*PI)
			block(Vector3(x,3,12),Vector3(4,6,16),"393043",true)
		block(Vector3(17,6,12),Vector3(13,3,17),"4a4055",true)
		block(Vector3(17,2,20),Vector3(5,5,1),"393043",true)

func villager(role,title,x,z):
	var point = marker("npc",title,Vector3(x,0,z))
	point.set_meta("role",role)
	point.set_meta("home",point.position)
	# The character host attaches a model here. No placeholder body parts.

func landmarks(tint):
	for side in [-1,1]:
		for z in [-33,32]:
			var h = rng.randf_range(13,26)
			solid(Vector3(side*31,h/2,z),Vector3(17,h,16))
			scenery.put("Ridge",Vector3(side*31,0,z),Vector3(9,h,8),z)
		# Stone lanterns mark the shrine road.
		solid(Vector3(side*3,.75,-9),Vector3(.45,1.5,.45))
		scenery.put("Lamp",Vector3(side*3,0,-9))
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
			solid(Vector3(x,3,z),Vector3(.85,6,.85))
		solid(Vector3(x,2,-31),Vector3(.5,4,8))
	scenery.put("Roof",Vector3(0,-.18,-31),Vector3(2.14,2,2.08))
	scenery.put("Hall",Vector3(0,0,-31))
	scenery.put("Seal",Vector3(0,0,-31),Vector3.ONE,0,Color(tint).lightened(.54))
	match index:
		1:
			house(13,10)
			marker("place","Riverbend",Vector3(12,0,5))
			house(21,10)
			villager("healer","Riverbend herbalist",14,5)
		2:
			for i in 6:
				block(Vector3(13+i*2,.06,12+sin(i)*3),Vector3(6,.12,5),"a3bb40",false,.5)
		3:
			for x in [-12,12]:
				for z in range(6,23,4):
					solid(Vector3(x,5,z),Vector3(2,10,3))
					scenery.put("Ice",Vector3(x,0,z))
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
				scenery.put("Wisteria",Vector3(x,0,10+i),Vector3.ONE,i)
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
	marker("enemy","Gate warden",Vector3(-15,0,13))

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
					var h = sin(u*PI)*sin(v*PI)*(1.9+.45*sin(10*u+index))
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
	for i in 7:
		scenery.put("Steps",Vector3(17+sin(i*1.2)*.8,.024,3+i*2.2))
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
			scenery.put("Ridge",outward*45+along*(i-8)*5,Vector3(5,h,5),i)
