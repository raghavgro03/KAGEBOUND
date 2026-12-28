extends "res://graphics/graphics_manager.gd"

var cinematic

func golden_hour(region := 0):
	if not cinematic:
		cinematic = preload("res://integration/light/golden_hour.gd").new()
		cinematic.install(self)
	cinematic.region = clampi(region,0,8)
	cinematic.update(self)

func set_quality(level:int) -> void:
	super(level)
	if is_inside_tree():
		get_tree().set_meta("cedar_detail",quality)
		get_tree().call_group("cedar_quality","apply_detail",quality)
	if cinematic:
		cinematic.configure(self)

func _init():
	for key in ["terrain","water","foliage"]:
		var mat = surfaces[key]
		var grain = mat.get_shader_parameter("grain") if key!="foliage" else null
		mat.shader = load("res://integration/light/"+key+".gdshader")
		if grain: mat.set_shader_parameter("grain",grain)
	surfaces["canopy"] = tree_material(Color.WHITE)

func bind(camera: Camera3D,key: DirectionalLight3D) -> void:
	if cinematic:
		cinematic.focus(view,0,false)
		cinematic = null
		env = Environment.new()
	super(camera,key)
	petals.mesh = leaf_mesh()
	last_speed = -1
	apply_wind()

func _process(delta: float) -> void:
	if not is_instance_valid(sun):
		return
	if not is_instance_valid(view):
		return
	rain.global_position = view.global_position + Vector3.UP * 7
	petals.global_position = view.global_position + Vector3.UP * 4
	rain.emitting = weather > .25
	petals.emitting = weather < .45
	elapsed += delta
	if day_seconds > 0:
		hour = fposmod(hour + delta * 24 / day_seconds, 24)
	weather = move_toward(weather, target_weather, delta * 0.2)
	surfaces.terrain.set_shader_parameter("wetness", weather)
	apply_wind()
	if cinematic:
		cinematic.update(self)
		return
	super(0.0)

func focus(distance_m:float,enabled:bool):
	if cinematic:
		cinematic.focus(view,distance_m,enabled and quality>=2)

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
	p.amount = maxi(4,roundi([10,18,30,42][quality]*clampf(intensity,.1,2)))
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
