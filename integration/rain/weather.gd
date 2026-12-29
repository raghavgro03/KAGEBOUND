extends RefCounted

const LOOKS = ["Golden rain", "Lantern night", "Clear dawn", "Regional"]
const LANTERN = preload("res://integration/rain/Waylight.glb")
var mode := 0
var mono := false
var blur := 0.
var inside := 0.

func toggle_film(gfx):
	mono=not mono
	gfx.get_tree().set_meta("cinema_bw",mono)
	lens.material.set_shader_parameter("mono",mono)
	lens.visible=mono or gfx.screen_level>=2
	return "Ink film" if mono else "Colour film"

var wet := .82
var night := 0.0
var reduced := false
var slate := ShaderMaterial.new()
var lens: ColorRect
var lamps: Array[Node3D] = []
var lights: Array[OmniLight3D] = []
var halo := GradientTexture2D.new()
var lamp_mesh: Mesh
var last_view := Vector3.INF
var nearest: Array[Vector3] = []

func _init():
	slate.shader = preload("res://integration/rain/slate.gdshader")
	slate.set_shader_parameter("stone",preload("res://integration/rain/Slate.png"))
	slate.set_shader_parameter("surface",preload("res://integration/rain/Surface.png"))
	slate.set_shader_parameter("relief",preload("res://integration/rain/Relief.png"))
	var prop = LANTERN.instantiate()
	lamp_mesh = prop.find_children("*","MeshInstance3D",true,false)[0].mesh
	prop.free()
	halo.width = 96
	halo.height = 96
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(.5,.5)
	halo.fill_to = Vector2(.5,0)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0,.17,.45,1])
	halo.gradient.colors = PackedColorArray([Color("fff2bf"),Color("ffac4daa"),Color("ff732538"),Color("ff6f1400")])

func install(gfx):
	mode = gfx.get_tree().get_meta("weather_mode",0)
	lens = ColorRect.new()
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lens.z_index = -50
	lens.material = ShaderMaterial.new()
	lens.material.shader = preload("res://integration/rain/lens.gdshader")
	gfx.add_child(lens)
	if gfx.get_tree().get_meta("cinema_bw",false): toggle_film(gfx)
	for i in 4:
		var light = OmniLight3D.new()
		light.light_color = Color("ff9a43")
		light.omni_range = 7.2
		light.omni_attenuation = 1.4
		light.hide()
		gfx.add_child(light)
		lights.append(light)
	update(gfx,0,true)

func dress(parent,positions):
	# Share the four material surfaces across all lamps in this region.
	var batch = MultiMeshInstance3D.new()
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.mesh = lamp_mesh
	batch.multimesh.instance_count = positions.size()
	batch.visibility_range_end = 53
	parent.add_child(batch)
	for i in positions.size():
		var pos = positions[i]
		batch.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
		var glow = Sprite3D.new()
		glow.texture = halo
		glow.pixel_size = .032
		glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.visibility_range_end = 42
		glow.position = pos+Vector3.UP*1.8
		glow.modulate.a = .48
		glow.render_priority = 1
		parent.add_child(glow)
		lamps.append(glow)
	last_view = Vector3.INF

func cycle(gfx):
	mode = (mode+1)%LOOKS.size()
	gfx.get_tree().set_meta("weather_mode",mode)
	return LOOKS[mode]

func update(gfx,delta: float,instant := false):
	var region = gfx.cinematic.region
	var target := 1.0 if mode==1 else 0.0
	var storm := .68
	if mode==1: storm = 1.
	if mode==2: storm = 0.
	if mode==3:
		target = 1.-smoothstep(5.,7.,gfx.hour)+smoothstep(17.,19.,gfx.hour)
		storm = .8 if region in [1,2,7] else .0
	gfx.set_weather(storm)
	if instant:
		gfx.weather = storm
		wet = minf(1.,storm*1.3)
		gfx.surfaces.terrain.set_shader_parameter("wetness",storm)
	night = target if instant else move_toward(night,target,delta*.62)
	wet = move_toward(wet,minf(1.,gfx.weather*1.3),delta*.12)
	slate.set_shader_parameter("wet",wet)
	slate.set_shader_parameter("rain",gfx.weather if not reduced else 0.)
	slate.set_shader_parameter("detailed",gfx.screen_level>=2)
	lens.visible = gfx.screen_level>=2 or mono
	blur=lerpf(blur,1. if gfx.field.surge else 0.,1.-exp(-22.*delta))
	lens.material.set_shader_parameter("streak",0. if reduced or gfx.combat_active else blur)
	if gfx.cinematic.forward:
		var p=gfx.field.origin
		var local=Vector2(fposmod(p.x+40,80)-40,fposmod(p.z+40,80)-40)
		var interior=absf(local.x+15)<4.6 and absf(local.y-9)<6. and gfx.field.region in [1,7] and gfx.get_parent().has_method("start_duel")
		inside=lerpf(inside,1. if interior else 0.,1.-exp(-3.*delta))
		gfx.env.tonemap_exposure=lerpf(1.02,1.24,night)+.39*inside
	lens.material.set_shader_parameter("blue",night)
	lens.material.set_shader_parameter("soft",not reduced)
	var eye: Vector3 = gfx.view.global_position
	if eye.distance_squared_to(last_view)>.6:
		last_view = eye
		nearest.clear()
		for lamp in lamps:
			if is_instance_valid(lamp) and lamp.is_visible_in_tree() and eye.distance_squared_to(lamp.global_position)<196:
				nearest.append(lamp.global_position)
		nearest.sort_custom(func(a,b): return eye.distance_squared_to(a)<eye.distance_squared_to(b))
	for i in lights.size():
		var l = lights[i]
		l.visible = i<nearest.size() and i<(2 if gfx.quality==0 else 4)
		if l.visible:
			l.global_position = nearest[i]
			l.light_energy = (.75+night*4.2)*(1.-smoothstep(8.,14.,eye.distance_to(nearest[i])))
