extends RefCounted

const AZIMUTH := -0.22
const TINT := ["e8c098","c69688","9ab78d","a8c5db","d89378","ddacbf","edce91","a591c2","f4ceb1"]
var sky_material := ShaderMaterial.new()
var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
var optics := CameraAttributesPractical.new()
var previous: CameraAttributes
var region := 0
var last_weather := -1.0
var last_region := -1

func install(gfx) -> void:
	previous = gfx.view.attributes
	sky_material.shader = preload("res://integration/light/forest_sky.gdshader")
	sky_material.set_shader_parameter("panorama", load("res://integration/light/forest_slope_1k.hdr"))
	sky_material.set_shader_parameter("azimuth", AZIMUTH)
	var env: Environment = gfx.env
	# Keep the reflection allocation stable during quality changes and scene exit.
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky.sky_material = sky_material
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL if forward else Sky.PROCESS_MODE_QUALITY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.4
	env.adjustment_saturation = 1.015
	env.adjustment_contrast = 1.01
	env.fog_sky_affect = .24
	env.fog_height = 1.2
	env.fog_height_density = .046
	env.fog_sun_scatter = .16
	env.glow_intensity = .14
	env.glow_hdr_threshold = 1.8
	env.ssao_radius = .62
	env.ssao_intensity = 1.25
	gfx.sun.shadow_blur = 1.45
	gfx.sun.shadow_normal_bias = 1.5
	gfx.sun.shadow_bias = .09
	configure(gfx)
	update(gfx)

func configure(gfx) -> void:
	gfx.env.ssao_enabled = forward and gfx.screen_level >= 2
	gfx.env.glow_enabled = gfx.screen_level >= 2
	gfx.env.glow_intensity = .14
	gfx.sun.light_angular_distance = .35 if forward and gfx.shadow_level >= 2 else 0.0

func update(gfx) -> void:
	var wet: float = gfx.weather
	if last_region == region and last_weather == wet and gfx.env.fog_light_color == sky_material.get_shader_parameter("mist"):
		return
	last_region = region
	last_weather = wet
	var elevation := atan(tan(PI*(.5-142.5/512.))/3.)
	var ray := Vector3(sin(AZIMUTH)*cos(elevation),sin(elevation),-cos(AZIMUTH)*cos(elevation))
	var sun: DirectionalLight3D = gfx.sun
	sun.look_at(sun.global_position - ray)
	sun.light_color = Color("ffdaaa").lerp(Color("ffeada"),wet)
	sun.light_energy = lerpf(1.72,.51,wet)
	var env: Environment = gfx.env
	env.ambient_light_color = Color("c3d7fa")
	env.ambient_light_energy = .77 if forward else .72
	env.fog_density = .0075 + wet*.014
	env.fog_light_color = Color("c6cfda").lerp(Color(TINT[region]),.38).lerp(Color("8296ae"),wet*.6)
	sky_material.set_shader_parameter("mist",env.fog_light_color)
	gfx.surfaces.water.set_shader_parameter("haze",env.fog_light_color)

func focus(camera: Camera3D, metres: float, enabled: bool) -> bool:
	if not enabled or not forward:
		if camera.attributes == optics:
			camera.attributes = previous
		return false
	optics.dof_blur_far_enabled = true
	optics.dof_blur_far_distance = maxf(.3, metres)
	optics.dof_blur_far_transition = 12
	optics.dof_blur_amount = .055
	camera.attributes = optics
	return true
