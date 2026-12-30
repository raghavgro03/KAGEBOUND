extends Node3D

const Kit = preload("res://integration/cedar/scenery.gd")
const REFLECT = 1 << 17
const LEVEL = .105
var game
var arrival := 0.
var mirror := SubViewport.new()
var eye := Camera3D.new()
var fill := SpotLight3D.new()
var layers := {}
var saved := {}
var backdrop
var rim := SpotLight3D.new()

func piece(mesh,mat,pos):
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func install(host):
	game = host
	global_position = game.arena_center
	for node in game.loaded[0].find_children("*","MultiMeshInstance3D",true,false):
		if node.get_meta("piece","") in ["Hall","Roof","Seal","Sedge"]:
			layers[node] = node.layers
			node.layers = 0
	for root in [game.champion,game.guardian,game.feedback]:
		for item in root.find_children("*","GeometryInstance3D",true,false):
			layers[item] = item.layers
			item.layers |= REFLECT
	var gate = piece(Kit.meshes.Torii,Kit.finish("Torii"),Vector3(0,.085,-5.85))
	gate.layers = REFLECT
	gate.scale = Vector3(.85,.75,.85)
	gate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var sky := QuadMesh.new()
	sky.size = Vector2(64,49)
	var dusk := ShaderMaterial.new()
	dusk.shader = preload("res://integration/duel/dusk.gdshader")
	backdrop = piece(sky,dusk,Vector3(0,17.35,-7.3))
	backdrop.layers = REFLECT
	mirror.world_3d = get_world_3d()
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(mirror)
	mirror.add_child(eye)
	eye.cull_mask = REFLECT
	eye.environment = game.gfx.env
	var water := ShaderMaterial.new()
	water.shader = preload("res://integration/duel/water.gdshader")
	water.set_shader_parameter("mirror",mirror.get_texture())
	var plane := PlaneMesh.new()
	plane.size = Vector2(31,16)
	piece(plane,water,Vector3(0,LEVEL,0))
	add_child(rim)
	rim.position = Vector3(-2,3.8,-5)
	rim.look_at(global_position+Vector3.UP)
	rim.spot_range = 14
	rim.spot_angle = 62
	rim.light_cull_mask = REFLECT
	rim.light_energy = 5.0
	rim.light_color = Color("ffa056")
	add_child(fill)
	fill.light_color = Color("ffd4aa")
	fill.light_energy = 3.2
	fill.spot_range = 12
	fill.spot_angle = 43
	fill.light_cull_mask = REFLECT
	var env = game.gfx.env
	for key in ["adjustment_contrast","adjustment_saturation","glow_hdr_threshold","glow_intensity"]:
		saved[key] = env.get(key)
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.12
	env.glow_hdr_threshold = 1.25
	sync()

func sync():
	var cam = game.camera
	var size = Vector2i(Vector2(get_viewport().size) * [.33,.45,.6,.8][game.gfx.quality])
	if mirror.size != size: mirror.size = size
	game.gfx.env.glow_intensity = .55
	eye.fov = cam.fov
	var pos = cam.global_position
	pos.y = 2*(global_position.y+LEVEL)-pos.y
	var reflection = Basis.from_scale(Vector3(1,-1,1))
	eye.global_transform = Transform3D(reflection*cam.global_basis*reflection,pos)
	fill.global_position = cam.global_position + Vector3.UP*1.2
	fill.look_at((game.player.global_position+game.enemy.body.global_position)*.5+Vector3.UP)

func restore():
	for item in layers:
		if is_instance_valid(item): item.layers = layers[item]
	for key in saved: game.gfx.env.set(key,saved[key])
	get_tree().call_group("cedar_quality","apply_detail",game.gfx.quality)
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	hide()
	queue_free()

func finish():
	var layer := CanvasLayer.new()
	game.add_child(layer)
	var image := TextureRect.new()
	layer.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	var brush := ShaderMaterial.new()
	brush.shader = preload("res://integration/duel/ink.gdshader")
	image.material = brush
	var size = get_viewport().get_visible_rect().size
	brush.set_shader_parameter("aspect",size.x/size.y)
	brush.set_shader_parameter("sun",game.camera.unproject_position(backdrop.global_position-Vector3.UP*14.8)/size)
	var a = game.camera.unproject_position(game.champion.socket_world("Weapon").origin)/size
	var b = game.camera.unproject_position(game.champion.socket_world("Tip").origin)/size
	var axis = (b-a).normalized()
	if axis.is_zero_approx(): axis = Vector2(.8,-.6)
	brush.set_shader_parameter("start",a-axis*.55)
	brush.set_shader_parameter("finish",b+axis*.55)
	var tween = layer.create_tween()
	tween.tween_method(func(value): brush.set_shader_parameter("t",value),0.,1.,.72)
	tween.tween_callback(layer.queue_free)
	return layer
