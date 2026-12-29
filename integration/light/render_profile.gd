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
	if cinematic:
		if is_instance_valid(view):
			cinematic.focus(view, 0.0, false)
		cinematic = null
		env = Environment.new()
	sun = key
	view = camera
	if rain == null:
		rain = precipitation(true)
		petals = precipitation(false)
		last_speed = -1.0
	clouds.shader = preload("res://shaders/clouds.gdshader")
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky.sky_material = clouds
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_sky_affect = 0.12
	env.fog_sun_scatter = 0.45
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	camera.environment = env
	set_quality(quality)
	_process(0.0)

# -1 follows F2. Overrides persist across preset changes, per manager.
var budgets := Vector4i(-1,-1,-1,-1)
var grass_level := 0
var particle_level := 0
var shadow_level := 0
var screen_level := 0

func set_quality(level: int) -> void:
	quality = clampi(level, 0, 3) as Quality
	if is_inside_tree():
		get_viewport().mesh_lod_threshold = [4.0, 2.0, 1.0, 0.6][quality]
		get_viewport().scaling_3d_scale = [0.7, 0.85, 1.0, 1.0][quality]
	apply_budgets()

func set_budgets(grass := -1, particles := -1, shadows := -1, screen := -1) -> void:
	budgets = Vector4i(grass,particles,shadows,screen).clampi(-1,3)
	apply_budgets()

func apply_budgets() -> void:
	grass_level = quality if budgets.x < 0 else budgets.x
	particle_level = quality if budgets.y < 0 else budgets.y
	shadow_level = quality if budgets.z < 0 else budgets.z
	screen_level = quality if budgets.w < 0 else budgets.w
	for patch in patches:
		patch.configure(grass_level)
	if not is_instance_valid(sun):
		return
	var drops: int = [96,240,480,920][particle_level]
	var leaves: int = [12,28,48,80][particle_level]
	if rain.amount != drops:
		rain.amount = drops
	if petals.amount != leaves:
		petals.amount = leaves
	sun.shadow_enabled = shadow_level > 0
	# Avoid drawing overlapping cascades on the Compatibility road.
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	sun.directional_shadow_max_distance = ([0,18,30,60] if compat else [0,20,34,60])[shadow_level]
	sun.directional_shadow_mode = ([0,0,0,2] if compat else [0,0,1,2])[shadow_level]
	clouds.set_shader_parameter("layers", screen_level + 2)
	env.glow_enabled = screen_level >= 2
	env.glow_intensity = 0.55
	if cinematic:
		cinematic.configure(self)
		if screen_level < Quality.HIGH:
			set_focus(0, false)

func set_weather(amount: float) -> void:
	target_weather = clampf(amount, 0, 1)

func _process(delta: float) -> void:
	if not is_instance_valid(sun):
		return
	if not is_instance_valid(view):
		return
	rain.global_position = view.global_position + Vector3.UP * 7 - view.global_basis.z * 5
	petals.global_position = view.global_position + Vector3.UP * 4
	rain.emitting = weather > .25
	petals.emitting = weather < .45
	elapsed += delta
	if day_seconds > 0:
		hour = fposmod(hour + delta * 24 / day_seconds, 24)
	var old_weather := weather
	weather = move_toward(weather, target_weather, delta * 0.2)
	if old_weather != weather:
		surfaces.terrain.set_shader_parameter("wetness", weather)
	apply_wind()
	if cinematic:
		cinematic.update(self)
		return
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
	surfaces.water.set_shader_parameter("haze", env.fog_light_color)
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
	var patch := preload("res://integration/light/grass.gd").new()
	patch.plant(points, surfaces.foliage)
	patch.configure(grass_level)
	patch.tree_exiting.connect(func(): patches.erase(patch), CONNECT_ONE_SHOT)
	patches.append(patch)
	return patch

enum Element { STORM, TIDE, EMBER, WIND, FROST, STONE, BLOOM, LIGHT }
const COLORS := ["ad91ff","33dfff","ff6525","75ffbc","bbecff","bc865c","ff88ba","ffdf75"]
const SHAPES := [
	Vector3(.035,.72,.035), Vector3(.09,.24,.09), Vector3(.08,.18,.08),
	Vector3(.024,.62,.024), Vector3(.08,.38,.08), Vector3(.27,.25,.22),
	Vector3(.16,.08,.04), Vector3(.045,.46,.045)
]
var rain: CPUParticles3D
var petals: CPUParticles3D
var view: Camera3D

func mote(size: Vector3, tint: Color, power: float) -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = power > 0
	mat.emission = tint
	mat.emission_energy_multiplier = power
	mesh.material = mat
	return mesh

func burst(at: Vector3, element: Element, tint := Color.TRANSPARENT) -> CPUParticles3D:
	var p: CPUParticles3D = preload("res://graphics/burst.tscn").instantiate()
	p.amount = [12,26,46,72][particle_level]
	p.mesh = mote(SHAPES[element], Color(COLORS[element]) if tint.a == 0 else tint, 0.0 if element == Element.STONE else 2.1)
	p.lifetime = [.42,1.1,1.3,1.0,.85,1.2,1.7,.95][element]
	p.direction = Vector3.UP
	p.spread = [155,66,38,100,140,54,90,28][element]
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = [9,6,4,5,4,7,3,6][element]
	p.gravity = Vector3.DOWN * [0,8,-1,0,2,12,1,-1][element]
	p.particle_flag_align_y = true
	if element in [Element.WIND,Element.BLOOM]:
		p.tangential_accel_min = 7
		p.tangential_accel_max = 10
		p.gravity.y = -0.5
	var fade := Curve.new()
	fade.add_point(Vector2(0,1))
	fade.add_point(Vector2(1,0))
	p.scale_amount_curve = fade
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.emitting = true
	return p

func transform_boss(at: Vector3, tint := Color("bd65ff")) -> void:
	burst(at, Element.STORM, tint)
	burst(at, Element.LIGHT, tint)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = .94
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	ring.material_override = mat
	add_child(ring)
	ring.global_position = at
	var flash := OmniLight3D.new()
	flash.light_color = tint
	flash.light_energy = 6
	flash.omni_range = 8
	ring.add_child(flash)
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3(6,1,6), .85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0, .85)
	tween.tween_property(flash, "light_energy", 0, .55)
	tween.chain().tween_callback(ring.queue_free)

func precipitation(is_rain: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.mesh = mote(Vector3(.009,.31,.009), Color("a6c5dc"), .22) if is_rain else leaf_mesh()
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(7,2,7) if is_rain else Vector3(10,2,10)
	if is_rain:
		p.mesh.size = Vector3(.009,.31,.009)
		p.mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		p.mesh.material.albedo_color = Color(.73,.85,1.,.29)
		p.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		p.preprocess = .8
	p.lifetime = 1.1 if is_rain else 6.0
	p.direction = Vector3(.12,-1,0) if is_rain else Vector3(.8,-1,0)
	p.spread = 2 if is_rain else 24
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 14 if is_rain else 1.7
	p.initial_velocity_max = p.initial_velocity_min * 1.2
	p.angular_velocity_max = 0 if is_rain else 240
	p.particle_flag_align_y = is_rain
	add_child(p)
	return p

var cinematic
var combat_active := false

func golden_hour(region := 0) -> void:
	assert(is_instance_valid(view), "Call bind before golden_hour")
	if not cinematic:
		cinematic = preload("res://integration/light/golden_hour.gd").new()
		cinematic.install(self)
	cinematic.region = clampi(region, 0, 8)
	cinematic.update(self)

func set_focus(metres: float, enabled := true) -> bool:
	return cinematic != null and cinematic.focus(view, metres, enabled and not combat_active and screen_level >= Quality.HIGH)

func set_combat_active(active: bool) -> void:
	combat_active = active
	if active and cinematic and view.attributes == cinematic.optics:
		set_focus(0, false)

var wind_direction := Vector2(1,0)
var wind_strength := 0.75
var last_speed := -1.0
var last_direction := Vector2.ZERO
var last_storm := -1.0
var crowns: Array[WeakRef] = []

func set_wind(direction_xz: Vector2, strength: float) -> void:
	wind_direction = direction_xz.normalized() if not direction_xz.is_zero_approx() else Vector2.RIGHT
	wind_strength = clampf(strength, 0, 2)
	apply_wind()

func apply_wind() -> void:
	if last_speed == wind_strength and last_direction == wind_direction and last_storm == weather:
		return
	last_speed = wind_strength
	last_direction = wind_direction
	last_storm = weather
	var speed := minf(2, wind_strength * (1 + weather))
	for mat in [surfaces.water, surfaces.foliage]:
		set_air(mat, speed)
	for i in range(crowns.size()-1,-1,-1):
		var crown = crowns[i].get_ref()
		if crown:
			set_air(crown, speed)
		else:
			crowns.remove_at(i)
	if is_instance_valid(petals):
		var drift := Vector3(wind_direction.x,0,wind_direction.y)*speed
		petals.direction = (Vector3.DOWN+drift).normalized()
		rain.direction = (Vector3.DOWN+drift*.16).normalized()

func set_air(mat: ShaderMaterial, speed: float) -> void:
	mat.set_shader_parameter("wind_dir", wind_direction)
	mat.set_shader_parameter("wind", speed)

func tree_material(tint: Color, texture: Texture2D = null) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://integration/light/trees.gdshader")
	mat.set_shader_parameter("tint", tint)
	if texture:
		mat.set_shader_parameter("leaves",texture)
	crowns.append(weakref(mat))
	last_speed = -1.0
	set_air(mat,minf(2,wind_strength*(1+weather)))
	return mat

func sparks(at: Vector3, normal: Vector3, intensity := 1.0) -> CPUParticles3D:
	var p := burst(at,Element.EMBER,Color("ffbf57"))
	p.emitting = false
	p.mesh = mote(Vector3(.014,.17,.014),Color("ffb04b"),3.0)
	p.amount = maxi(4,roundi([8,16,26,40][particle_level]*clampf(intensity,.1,2)))
	p.lifetime = .42
	p.gravity = Vector3.DOWN*12
	p.direction = normal.normalized() if not normal.is_zero_approx() else Vector3.UP
	p.spread = 52
	p.initial_velocity_min = 3
	p.initial_velocity_max = 8
	p.restart()
	p.emitting = true
	return p

func leaf_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(.075,.012,0)
	var stem := Vector3(-.055,-.018,0)
	for side in [-1,1]:
		for v in [stem,Vector3(0,.01,.032*side),tip]:
			st.add_vertex(v)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color("e09341")
	st.set_material(mat)
	return st.commit()

func set_ground(albedo: Texture2D, normal: Texture2D, orm: Texture2D, metres := 2.0) -> void:
	var mat: ShaderMaterial = surfaces.terrain
	mat.set_shader_parameter("base_map",albedo)
	mat.set_shader_parameter("normal_map",normal)
	mat.set_shader_parameter("orm",orm)
	mat.set_shader_parameter("tile_m",clampf(metres,.25,16))
	mat.set_shader_parameter("mapped", albedo != null and normal != null and orm != null)

func ground_contact(actor: Node3D, lift := .045) -> MeshInstance3D:
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.25,.94)
	shadow.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://integration/light/contact.gdshader")
	shadow.material_override = mat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(shadow)
	shadow.position.y = lift
	return shadow
