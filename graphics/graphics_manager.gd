extends Node3D

enum Quality { LOW, MEDIUM, HIGH, ULTRA }
@export_range(0, 24) var hour := 7.0
@export var day_seconds := 600.0
@export var quality := Quality.LOW
var weather := 0.0
var target_weather := 0.0
var env := Environment.new()
var clouds := ShaderMaterial.new()
var sun: DirectionalLight3D
var elapsed := 0.0

func bind(camera: Camera3D, key: DirectionalLight3D) -> void:
	sun = key
	clouds.shader = preload("res://shaders/clouds.gdshader")
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky.sky_material = clouds
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_sun_scatter = 0.45
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	camera.environment = env
	set_quality(quality)
	_process(0.0)

func set_quality(level: int) -> void:
	quality = clampi(level, 0, 3) as Quality
	for patch in patches:
		patch.configure(quality)
	if not is_instance_valid(sun):
		return
	sun.shadow_enabled = quality > 0
	sun.directional_shadow_max_distance = [0, 28, 55, 90][quality]
	sun.directional_shadow_mode = [0, 0, 1, 2][quality]
	clouds.set_shader_parameter("layers", quality + 2)
	env.glow_enabled = quality >= 2
	env.glow_intensity = 0.55
	get_viewport().mesh_lod_threshold = [4.0, 2.0, 1.0, 0.6][quality]
	get_viewport().scaling_3d_scale = [0.7, 0.85, 1.0, 1.0][quality]

func set_weather(amount: float) -> void:
	target_weather = clampf(amount, 0, 1)

func _process(delta: float) -> void:
	if not is_instance_valid(sun):
		return
	elapsed += delta
	if day_seconds > 0:
		hour = fposmod(hour + delta * 24 / day_seconds, 24)
	weather = move_toward(weather, target_weather, delta * 0.2)
	surfaces.terrain.set_shader_parameter("wetness", weather)
	for mat in [surfaces.water, surfaces.foliage]:
		mat.set_shader_parameter("wind", 0.75 + weather * 1.15)
	var angle := (hour - 6) * PI / 12
	var day := smoothstep(-0.14, 0.75, sin(angle))
	var direction := Vector3(-0.32, sin(angle), -cos(angle)).normalized()
	sun.look_at(sun.global_position + (-direction if direction.y >= 0 else direction))
	sun.light_color = Color("8eaaff").lerp(Color("ffbd83"), smoothstep(0, 0.3, day)).lerp(Color("fff3db"), day)
	sun.light_energy = (0.23 + day * 1.45) * (1 - weather * 0.75) * smoothstep(0, 0.1, absf(direction.y))
	env.ambient_light_energy = 0.4 + day * 0.38
	env.ambient_light_color = Color("6479be").lerp(Color("d7e6ff"), day)
	env.fog_density = 0.009 + weather * 0.032
	env.fog_light_color = Color("33365a").lerp(Color("f6bfaa"), smoothstep(0, 0.36, day)).lerp(Color("b4cee0"), day).lerp(Color("687788"), weather * 0.65)
	clouds.set_shader_parameter("daylight", day)
	clouds.set_shader_parameter("storm", weather)
	clouds.set_shader_parameter("sun_dir", direction)
	clouds.set_shader_parameter("drift", elapsed * 0.022)

var patches: Array[MultiMeshInstance3D] = []
var surfaces := {
	"terrain": preload("res://assets/graphics/terrain.tres").duplicate(),
	"water": preload("res://assets/graphics/water.tres").duplicate(),
	"foliage": preload("res://assets/graphics/foliage.tres").duplicate()
}

func grass_patch(points: Array[Transform3D]) -> MultiMeshInstance3D:
	var patch := preload("res://graphics/grass.gd").new()
	patch.plant(points, surfaces.foliage)
	patch.configure(quality)
	patch.tree_exiting.connect(func(): patches.erase(patch), CONNECT_ONE_SHOT)
	patches.append(patch)
	return patch
