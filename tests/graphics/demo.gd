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
	lanterns(ink)
	fx.set_quality(0)
	if "--costs" in OS.get_cmdline_user_args():
		feature_costs()
		return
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
		save_frame("dawn%d"%q)
	fx.hour = 11
	camera.rotation_degrees.x = 30
	for i in 4:
		await RenderingServer.frame_post_draw
	save_frame("clouds")
	camera.look_at(Vector3(0, 2.6, -5))
	await check_effects()
	get_tree().quit()

func _unhandled_key_input(event: InputEvent):
	if not event.is_pressed() or event.is_echo():
		return
	var code := int(event.keycode)
	if code >= KEY_1 and code <= KEY_8:
		fx.burst(Vector3(0,1,-3), code - KEY_1)
	if code >= KEY_F1 and code <= KEY_F4:
		fx.set_quality(code - KEY_F1)
	match code:
		KEY_B: fx.transform_boss(Vector3(0,1,-3))
		KEY_R: fx.set_weather(1 - fx.target_weather)
		KEY_T: fx.hour = fposmod(fx.hour + 4, 24)

func lanterns(ink: Material):
	var paper := StandardMaterial3D.new()
	paper.emission_enabled = true
	paper.emission = Color("ff6519")
	paper.emission_energy_multiplier = 1.35
	paper.albedo_color = Color("ff6434")
	for i in 14:
		var x := (1 if i%2 else -1)*randf_range(2.2,4.4)
		var z := 1.5 - 1.8 * floori(i * .5)
		put(BoxMesh.new(), Vector3(x,.13,z), Vector3(.52,.16,.52), ink)
		put(BoxMesh.new(), Vector3(x,.47,z), Vector3(.36,.53,.36), paper)
		put(BoxMesh.new(), Vector3(x,.76,z), Vector3(.45,.07,.45), ink)

func check_effects():
	fx.set_quality(1)
	fx.hour = 22
	fx.set_weather(1)
	fx._process(5)
	assert(fx.weather == 1)
	for i in 8:
		fx.burst(Vector3(i-3.5,1,-2), i)
	fx.transform_boss(Vector3(0,1,-3))
	await get_tree().create_timer(.24).timeout
	await RenderingServer.frame_post_draw
	save_frame("storm")
	await get_tree().create_timer(2.5).timeout
	assert(fx.get_child_count() == 2)
	fx.set_weather(0)
	fx._process(5)
	assert(fx.weather == 0)
	print("PASS weather, eight elements and transformation cleanup")

func save_frame(label: String):
	var path := "user://kagebound_" + label + ".png"
	var frame := get_viewport().get_texture().get_image()
	var result := frame.save_png(path)
	assert(result == OK)
	print(ProjectSettings.globalize_path(path))

# Wall-clock cost of removing one feature from a fixed, rainy HDR shoreline.
# Keep this separate from the original four-tier clock-sky benchmark.
func feature_costs():
	fx.day_seconds = 0
	fx.golden_hour(0)
	fx.set_weather(1)
	fx._process(5)
	var flat := StandardMaterial3D.new()
	flat.albedo_color = Color("435b51")
	var rocks := []
	var water
	for child in get_children():
		if child is MeshInstance3D:
			if child.material_override == fx.surfaces.terrain:
				rocks.append(child)
			if child.material_override == fx.surfaces.water:
				water = child
	for q in [0,2]:
		fx.set_quality(q)
		for feature in ["full","grass","rain","shadows","bloom","water","terrain","fog","reflections","repeat"]:
			for patch in fx.patches:
				patch.visible = feature != "grass"
			fx.rain.visible = feature != "rain"
			fx.sun.shadow_enabled = q > 0 and feature != "shadows"
			fx.env.glow_enabled = q >= 2 and feature != "bloom"
			fx.env.fog_enabled = feature != "fog"
			fx.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if feature == "reflections" else Environment.REFLECTION_SOURCE_SKY
			water.material_override = flat if feature == "water" else fx.surfaces.water
			for rock in rocks:
				rock.material_override = flat if feature == "terrain" else fx.surfaces.terrain
			for i in 5:
				await RenderingServer.frame_post_draw
			var samples := []
			var t := Time.get_ticks_usec()
			for i in 11:
				await RenderingServer.frame_post_draw
				var now := Time.get_ticks_usec()
				samples.append((now-t)*.001)
				t = now
			samples.sort()
			print("COST ",q," ",feature," ",samples[5]," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("PASS costs")
	get_tree().quit()
