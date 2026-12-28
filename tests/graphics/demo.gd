extends Node3D

var fx := preload("res://graphics/graphics_manager.gd").new()
var camera := Camera3D.new()

func _ready():
	add_child(camera)
	add_child(fx)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	fx.bind(camera, sun)
	for q in 4:
		fx.set_quality(q)
		assert(sun.shadow_enabled == (q > 0))
	seed(404)
	camera.position = Vector3(0, 2.1, 9)
	camera.look_at(Vector3(0, 2.6, -5))
	camera.fov = 56
	fx.hour = 6.85
	var lake := PlaneMesh.new()
	lake.size = Vector2(180, 180)
	lake.subdivide_width = 150
	lake.subdivide_depth = 150
	put(lake, Vector3.ZERO, Vector3.ONE, fx.surfaces.water)
	var rock := preload("res://assets/graphics/crag.obj")
	for i in 52:
		var z := randf_range(-80, -29)
		put(rock, Vector3(randf_range(-85, 85), -3, z), Vector3(13, randf_range(6, 26), 11), fx.surfaces.terrain)
	for sign_x in [-1, 1]:
		for i in 25:
			var z := randf_range(-21, 10)
			var r := randf_range(0.4, 3)
			put(rock, Vector3(sign_x*(6-z*.24+randf_range(-2,3)), 0, z), Vector3(r, r*randf_range(.4,1.6), r), fx.surfaces.terrain)
	for i in 18:
		put(rock, Vector3(randf_range(-6,6), -.55, randf_range(6,9)), Vector3(2,1,2), fx.surfaces.terrain)
	for x in [-4, 0, 4]:
		var points: Array[Transform3D] = []
		for i in 1600:
			var basis := Basis(Vector3.UP, randf()*TAU).scaled(Vector3.ONE*randf_range(.6,1.8))
			points.append(Transform3D(basis, Vector3(randf_range(-2,2), .3, randf_range(-1.5,1.5))))
		var patch := fx.grass_patch(points)
		add_child(patch)
		patch.position = Vector3(x,0,7)
	var lacquer := StandardMaterial3D.new()
	lacquer.albedo_color = Color("b3381b")
	lacquer.roughness = .35
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color("24202a")
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffc660")
	gold.metallic = .5
	var post := CylinderMesh.new()
	for x in [-2,2]:
		put(post,Vector3(x,2.6,-4),Vector3(.45,3, .45),lacquer)
		for y in [.25,4.9]:
			put(post,Vector3(x,y,-4),Vector3(.56,.36,.56),ink)
			put(post,Vector3(x,y+.37,-4),Vector3(.58,.035,.58),gold)
	put(BoxMesh.new(),Vector3(0,4,-4),Vector3(6,.33,.28),lacquer)
	put(BoxMesh.new(),Vector3(0,5,-4),Vector3(7,.38,.6),lacquer)
	put(BoxMesh.new(),Vector3(0,4.5,-3.82),Vector3(.68,1,.2),gold)
	put(BoxMesh.new(),Vector3(0,4.5,-3.7),Vector3(.57,.89,.1),ink)
	for i in range(-16,17):
		var cap := put(BoxMesh.new(),Vector3(i*.24,5.33+i*i*.0017,-4),Vector3(.26,.34,.84),ink)
		cap.rotation.z = i*.014
	if "--bench" in OS.get_cmdline_user_args():
		benchmark()

func put(mesh: Mesh, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.scale = size
	add_child(node)
	return node

func benchmark():
	fx.day_seconds = 0
	for q in 4:
		fx.set_quality(q)
		for i in 10:
			await RenderingServer.frame_post_draw
		var start := Time.get_ticks_usec()
		for i in 30:
			await RenderingServer.frame_post_draw
		print("tier ", q, " fps ", 30000000.0/(Time.get_ticks_usec()-start))
		var frame := get_viewport().get_texture().get_image()
		assert(frame.save_png("/tmp/dawn%d.png"%q) == OK)
	get_tree().quit()
