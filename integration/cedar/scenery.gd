extends Node3D

# Raw GLB works without editor imports, just like pavilion.glb.
static var meshes := {}
static var finishes := {}
var batches := {}
var pending := []
var surfaces
var biome := 0
const LEAF = ["cc3820","bc6227","7a9a47","a3bfbd","d68121","be75a9","ebaf20","82232a","d73718"]
var hue: Color
var max_batch_us := 0

const PAIRS = {"Spray":"Distant","Bark":"BarkFar","Roof":"RoofFar","Cedar":"CedarFar"}
const SPLIT = [11,15,19,25]
const LIMIT = [48,60,78,90]
var detail := 2
var cell_override := 0

func _enter_tree():
	add_to_group("cedar_quality")
	cell_override = clampi(get_tree().get_meta("cedar_cell",0),0,80)
	apply_detail(get_tree().get_meta("cedar_detail",2))

func apply_detail(level: int):
	detail = clampi(level,0,3)
	for group in get_children():
		if group.has_meta("piece"):
			set_range(group)

func set_range(group: MultiMeshInstance3D):
	var key = group.get_meta("piece")
	var lod = group.get_meta("lod")
	var simple = detail==0 and key in ["Roof","Cedar"]
	var end = 90 if key=="Ridge" else LIMIT[detail]
	group.visible = not (simple and lod==0)
	group.visibility_range_begin = SPLIT[detail] if lod==1 and not simple else 0
	group.visibility_range_end = SPLIT[detail] if lod==0 or key in ["Sedge","Track"] else end

	# Hysteresis only at the outer cull boundary. The near/far swap
	# keeps zero margin so paired meshes never overlap or leave gaps.
	if key=="Silver":
		group.visibility_range_end=[13.,22.,32.,44.][detail]
		group.multimesh.visible_instance_count=int(group.multimesh.instance_count*[.18,.44,.78,1.][detail])
	group.visibility_range_end_margin = 0.0 if lod==0 else (0.75 if key in ["Sedge","Track"] else 1.5)

func surface(key,part):
	if surfaces:
		if surfaces.get(key):
			return surfaces[key]
		if key in ["Spray","Fir","Wisteria"] and surfaces.get("canopy"):
			return surfaces.canopy
		if key=="Sedge" and surfaces.get("foliage"):
			return surfaces.foliage
	return finish(part)

static func prepare():
	if not meshes.is_empty():
		return
	var library = preload("res://integration/cedar/cedar.glb").instantiate()
	for piece in library.find_children("*","MeshInstance3D",true,false):
		meshes[String(piece.name)] = piece.mesh
	library.free()

static func finish(key):
	if not finishes.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = .21 if key in ["Falls","Deck"] else .88
		if key in ["Cedar","CedarFar","Hall","Bark","BarkFar","Torii","Deck","Fence","Lookout","Lamp","Roof","RoofFar","Crag","Ridge","Bell","Isle","Bamboo"]:
			weather(m)
			m.uv1_world_triplanar = false
			m.uv1_scale = Vector3(2.5,.105,2.5) if key!="Deck" else Vector3(.105,2.5,2.5)
			m.albedo_color = Color(1.37,1.31,1.24)
		finishes[key] = m
	return finishes[key]

func put(key, pos, scale_by=Vector3.ONE, yaw=0.0, color=Color.WHITE):
	var cell = 26
	if PAIRS.has(key):
		cell = cell_override if cell_override else 12
	var zone = Vector2i(floor(pos.x/cell),floor(pos.z/cell))
	var id = [key,zone]
	if not batches.has(id):
		batches[id] = []
	batches[id].append([Transform3D(Basis(Vector3.UP,yaw).scaled_local(scale_by),pos),color])

func plant(p,h):
	var size = Vector3(1,h/5.4,1)
	var yaw = sin(p.x+p.z)*5
	put("Bark",p,size,yaw)
	put("Spray",p,size,yaw,Color("ffb622" if biome in [0,4,8] and cos(p.z*1.3)>0.55 else LEAF[biome]).lightened(.035*(1+sin(p.z))))
	put("Sedge",p,size*1.65,yaw,Color("61723e"))

func home(p,yaw):
	put("Cedar",p,Vector3.ONE,yaw)
	put("Roof",p,Vector3.ONE,yaw)
	put("Lamp",p+Vector3(2.37,0,2.91).rotated(Vector3.UP,yaw),Vector3.ONE*.85)

func flush():
	for id in batches.keys():
		if id[0] in ["Sedge","Track","Crag"]:
			pending.append(id)
		else:
			emit_batch(id)
	set_process(not pending.is_empty())

func _process(_delta):
	var start = Time.get_ticks_usec()
	while not pending.is_empty():
		emit_batch(pending.pop_back())
		if Time.get_ticks_usec()-start>750:
			break
	max_batch_us = maxi(max_batch_us,Time.get_ticks_usec()-start)
	set_process(not pending.is_empty())

func emit_batch(id):
	var key = id[0]
	var far = PAIRS.get(key)
	var choices = [key,far] if far else [key]
	for part in choices:
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.use_colors = true
		data.mesh = meshes[part]
		data.instance_count = batches[id].size()
		for i in data.instance_count:
			var item = batches[id][i]
			data.set_instance_transform(i,item[0])
			data.set_instance_color(i,item[1])
		var group := MultiMeshInstance3D.new()
		group.multimesh = data
		group.material_override = surface(key,part)
		group.set_meta("piece",key)
		group.set_meta("lod",choices.find(part) if far else -1)
		set_range(group)
		if part in ["Sedge","Track","Distant","Falls","Silver"]:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(group)
	batches.erase(id)

# Local fallback. Triplanar sampling keeps the same grain scale across seams.
static var grain: ImageTexture
static func weather(m: StandardMaterial3D):
	if m.albedo_texture:
		return
	if grain == null:
		var noise := FastNoiseLite.new()
		noise.seed = 317
		noise.frequency = .086
		noise.fractal_octaves = 5
		var img = noise.get_seamless_image(256,256)
		var pixels = img.get_data()
		for i in pixels.size():
			pixels[i] = 103 + int(pixels[i] * .42)
		img.set_data(256,256,false,Image.FORMAT_L8,pixels)
		img.generate_mipmaps()
		grain = ImageTexture.create_from_image(img)
	m.albedo_texture = grain
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE*.18
	m.albedo_color = m.albedo_color.lightened(.18)

func regional(id: int, road: bool):
	# Elevated and lateral accents only. The center strip stays open.
	verge(id,road)
	var rng=RandomNumberGenerator.new()
	rng.seed=1549+id
	for side in [-1,1]:
		var verge_x=4.74 if road else 2.8
		var thick=id in [0,4,6,8]
		for j in (340 if thick else 135):
			var z=rng.randf_range(-29.,10. if road else 34.)
			if not road and (absf(z+19.)<4. or absf(z)<3.): continue
			var x=side*(verge_x+rng.randf_range(0,2.6 if road else 4.8))
			if absf(sin(x*1.3+z*.34))<.2: continue
			var h=rng.randf_range(.56,1.15)*(.87+.22*cos(.64*z))
			put("Silver",Vector3(x,0,z),Vector3(h,h,h),rng.randf()*TAU)
		if id in [0,1,4,6,7,8]:
			put("Lookout",Vector3(side*18.,0,-23. if road else -26.),Vector3.ONE*(1.26 if id==7 else .85),side*.23)
		for j in 4:
			put("Fence",Vector3(side*(6.8 if road else 8.),0,-13.+j*5.6),Vector3.ONE,PI/2)
		if id in [4,6,8]:
			for j in 6:
				plant(Vector3(side*(13.+sin(j)),0.,-14.+4*j),6.+cos(j))
		if id==7:
			for j in 4:
				put("Hall",Vector3(side*16.,0,-12.+j*6.),Vector3(.65,1.1,.72),PI/2)
				put("Roof",Vector3(side*16.,2.,-12.+j*6.),Vector3(.9,.84,1.),PI/2)
	# Break up the straight verge with staggered low clumps below eye level.
	for side in [-1,1]:
		for j in 9:
			var z0 = -14.5+j*1.27
			var p0 = Vector3(side*(4.9+.21*sin(j*3) if road else 3.45+.65*cos(j+id)),0,z0)
			var cover = Color("889459").lerp(hue,.32)
			put("Sedge",p0,Vector3(1.4,.57+.21*cos(j),1.1),j*1.8,cover)
			if j%3==0:
				put("Crag",p0+Vector3(side*.57,-.1,0),Vector3(.69,.52,.75),j)
	var z = -22 if road else -31
	var x = 12 if road else 19
	match id:
		1:
			put("Bell",Vector3(0,2.48,z))
			if road:
				put("Roof",Vector3(0,2.4,z),Vector3(1.5,1,1.2))
		2:
			for side in [-1,1]:
				for j in 9:
					if not road and abs(z+j*2.6+19)<4:
						continue
					put("Bamboo",Vector3(side*(7+sin(j)),0,z+j*2.6),Vector3(1,.67+.18*sin(j),1),j)
		3:
			for side in [-1,1]:
				put("Ice",Vector3(side*x,0,z),Vector3(2,1.8,2))
		4:
			for j in 3:
				put("String",Vector3(0,0,7-j*9))
		5:
			for side in [-1,1]:
				for j in 2:
					var anchor = Vector3(side*8,0,z+j*4)
					plant(anchor,6.5)
					put("Wisteria",anchor,Vector3.ONE,j)
		6:
			for j in 7:
				put("Isle",Vector3(-18+j*6,12+sin(j)*4,z if road else 15),Vector3.ONE,j)
		7:
			put("Halo",Vector3(0,17,z+.35),Vector3.ONE*7)
	for side in [-1,1]:
		for i in 7:
			var p = Vector3(side*(x+4+sin(i*3)*2),0,z+4*i)
			if not road and abs(p.z+19)<4:
				continue
			var size = Vector3.ONE*(.85+.44*abs(sin(i+id)))
			if id in [0,1,4,6,7,8]:
				put("Fir",p,size,i,hue.lightened(.5))
			if id in [0,1,2,4,5,7,8]:
				put("Crag",p,size,i)
			put("Sedge",Vector3(side*4.8,0,z+i*4),size,i,hue)

func verge(id: int, road: bool):
	# Pairs flank the approach, leaving the crossroads, water and entrances clear.
	for side in [-1,1]:
		for j in 4:
			var z = -13+3*j
			var p = Vector3(side*(7.1+.54*sin(j)),0,z)
			var accent = Vector3(side*5.5,0,z)
			var size = .8+.21*sin(j*4+side)
			match id:
				1:
					if j%2 == 0:
						plant(p,5.8+j*.5)
					put("Lamp",accent,Vector3.ONE*size)
				2:
					for k in 4:
						put("Bamboo",p+Vector3(side*k*.85,0,k*.46),Vector3(1,.61+.28*sin(j+k),1),k)
					put("Crag",accent,Vector3(1,.72,1.3),j,Color("beff69"))
				3:
					put("Fir",p,Vector3.ONE*1.57,j,Color("d5f1ff"))
					put("Ice",accent,Vector3(.62,.28*size,.6),j)
				4:
					put("Lamp",accent)
					if not road:
						put("Fir",p,Vector3.ONE*1.3,j)
				5:
					if j%2==0:
						plant(p,6.2)
						put("Wisteria",p,Vector3.ONE,j)
					put("Crag",accent,Vector3.ONE*size,j)
				6:
					put("Crag",p,Vector3(1.6,1.4,1.2),j)
					if j%2==0:
						put("Isle",Vector3(side*13,9+j*2,z),Vector3.ONE*size,j)
				7:
					put("Lamp",accent,Vector3.ONE*1.25)
					if j%2==0:
						plant(p,7.8)
				0,8:
					put("Sedge",Vector3(side*4.7,0,z),Vector3(2,.74,1.6),j,hue)
