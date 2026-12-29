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
var last_night := -1.0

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
	var high = forward and gfx.screen_level>=2
	if forward:
		gfx.view.get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if high else Viewport.SCREEN_SPACE_AA_DISABLED
	var env: Environment = gfx.env
	env.volumetric_fog_enabled=high
	env.volumetric_fog_length=55.
	env.volumetric_fog_detail_spread=1.65
	env.volumetric_fog_anisotropy=.68
	env.volumetric_fog_ambient_inject=.28
	env.volumetric_fog_sky_affect=.16
	env.ssr_enabled=high
	env.ssr_max_steps=48 if gfx.screen_level==3 else 24
	env.ssil_enabled=forward and gfx.screen_level==3
	env.ssil_radius=1.6
	env.ssil_intensity=.92
	gfx.sun.light_volumetric_fog_energy=1.45
	last_weather=-1.
	gfx.env.ssao_enabled = forward and gfx.screen_level >= 2
	gfx.env.glow_enabled = gfx.screen_level >= 2
	gfx.env.glow_intensity = .23 + maxf(0.,last_night)*.17
	gfx.sun.light_angular_distance = .35 if forward and gfx.shadow_level >= 2 else 0.0

func update(gfx) -> void:
	# Quantize sky changes to avoid rebuilding a radiance cubemap every frame.
	var wet: float = snappedf(gfx.weather,.05)
	var night: float = snappedf(gfx.climate.night,.05) if "climate" in gfx else 0.
	if last_night == night and last_region == region and last_weather == wet and gfx.env.fog_light_color == sky_material.get_shader_parameter("mist"):
		return
	last_night = night
	last_region = region
	last_weather = wet
	var elevation := atan(tan(PI*(.5-142.5/512.))/3.)
	var ray := Vector3(sin(AZIMUTH)*cos(elevation),sin(elevation),-cos(AZIMUTH)*cos(elevation))
	var sun: DirectionalLight3D = gfx.sun
	sun.look_at(sun.global_position - ray)
	sun.light_color = Color("ffc773").lerp(Color("a4caff"),night)
	sun.light_energy = lerpf(2.3-.85*wet,.63,night)
	var env: Environment = gfx.env
	env.ambient_light_color = Color("c2d9ff").lerp(Color("819fdb"),night)
	env.ambient_light_energy = lerpf(.69,.49,night)
	env.fog_density = .009 + wet*.009 + night*.007
	env.fog_light_color = Color("ffd698").lerp(Color(TINT[region]),.23).lerp(Color("b6bfce"),wet*.39).lerp(Color("324c76"),night)
	if env.volumetric_fog_enabled:
		env.fog_density*=.64
		env.volumetric_fog_density=.006+.005*wet
		env.volumetric_fog_albedo=Color("fff1d5").lerp(Color("8cb5eb"),night)
	env.fog_sun_scatter = lerpf(.24,.075,night)
	env.adjustment_contrast = 1.055
	env.adjustment_saturation = 1.07
	env.glow_intensity = .23 + night*.17
	env.tonemap_exposure=lerpf(1.02,1.24,night) if forward else 1.
	env.fog_height_density=.075
	sky_material.set_shader_parameter("night",night)
	sky_material.set_shader_parameter("ray",ray)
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
