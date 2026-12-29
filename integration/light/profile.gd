extends "res://integration/light/render_profile.gd"
## Drop-in profile for the combined host. The base manager owns the only sky and key.
var field=preload("res://integration/light/field.gd").new()
var climate = preload("res://integration/rain/weather.gd").new()

func golden_hour(region := 0) -> void:
	super(region)
	if not climate.lens:
		add_child(field)
		climate.install(self)

func _process(delta: float) -> void:
	if cinematic and is_instance_valid(view) and climate.lens:
		climate.update(self, delta)
		field.tick(self,delta)
	super(delta)

func _init() -> void:
	for key in ["terrain","water","foliage"]:
		var mat = surfaces[key]
		var grain = mat.get_shader_parameter("grain") if key!="foliage" else null
		mat.shader = load("res://integration/light/"+key+".gdshader")
		if grain: mat.set_shader_parameter("grain",grain)
	var canopy := tree_material(Color.WHITE)
	canopy.set_shader_parameter("instance_tint", true)
	surfaces["canopy"] = canopy
	var silver=ShaderMaterial.new()
	silver.shader=preload("res://integration/light/silver.gdshader")
	surfaces["Silver"]=silver
	crowns.append(weakref(silver))

func set_quality(level: int) -> void:
	super(level)
	if climate.lens: climate.lens.visible = screen_level >= 2 or climate.mono
	if is_inside_tree():
		get_tree().set_meta("cedar_detail",quality)
		get_tree().call_group("cedar_quality","apply_detail",quality)
		for kit in get_tree().get_nodes_in_group("cedar_quality"):
			_prepare_kit(weakref(kit))

func focus(distance_m: float, enabled: bool) -> void:
	# Journey owns fight. The legacy road is continuously combat-capable.
	var host := get_parent()
	if host.has_method("start_duel"):
		set_combat_active(host.get("fight") != null)
	else:
		var world=host.get_parent()
		var active=false
		if world and world.has_method("wind_target"):
			for e in world.foes:
				if e.p.position.distance_squared_to(world.hero.position)<30.25:
					active=true
					break
		set_combat_active(active)
	set_focus(distance_m, enabled)

func bind(camera: Camera3D, key: DirectionalLight3D) -> void:
	# Adopt the scene-owned environment. Preserve the same object for all cameras.
	var world_env := camera.get_world_3d().environment
	if world_env and not cinematic:
		env = world_env
	elif camera.environment and not cinematic:
		env = camera.environment
	super(camera,key)

# One active manager per viewport. Keep this allocation fixed through F2 changes.
const SHADOW_SETTINGS := "rendering/lights_and_shadows/directional_shadow/"
var saved_atlas := 0
var compatibility := false
var matte_variants := {}

func _enter_tree() -> void:
	compatibility = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if compatibility:
		saved_atlas = ProjectSettings.get_setting(SHADOW_SETTINGS + "size")
		if saved_atlas > 2048:
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
	get_tree().node_added.connect(_watch_kit)

func _exit_tree() -> void:
	get_tree().node_added.disconnect(_watch_kit)
	if saved_atlas > 2048:
		RenderingServer.directional_shadow_atlas_set_size(saved_atlas, ProjectSettings.get_setting(SHADOW_SETTINGS + "16_bits"))

func _watch_kit(node: Node) -> void:
	if node.is_in_group("cedar_quality"):
		_prepare_kit.call_deferred(weakref(node))

func _prepare_kit(reference: WeakRef) -> void:
	var kit = reference.get_ref()
	if not compatibility or not is_instance_valid(kit) or not kit.is_inside_tree():
		return
	var low := quality == Quality.LOW
	_road_lod(kit,low)
	for batch in kit.get_children():
		if not batch is MultiMeshInstance3D or not batch.has_meta("piece"):
			continue
		if batch.has_meta("kage_original"):
			if not low:
				batch.material_override = batch.get_meta("kage_original")
				batch.remove_meta("kage_original")
			continue
		var mat := batch.material_override as StandardMaterial3D
		if not low or not mat or mat.roughness < .8 or mat.albedo_texture:
			continue
		if not matte_variants.has(mat):
			var simple: StandardMaterial3D = mat.duplicate()
			simple.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
			simple.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			matte_variants[mat] = simple
		batch.set_meta("kage_original",mat)
		batch.material_override = matte_variants[mat]
	_prepare_shadows(kit)

# The host emits the near and far MultiMeshes consecutively from the same
# transform list. Keep their independent visible LODs and cast only once.
func _prepare_shadows(kit: Node) -> void:
	if kit.has_meta("kage_shadow_ready"):
		return
	var batches := kit.get_children()
	for i in range(1,batches.size()):
		var near = batches[i-1]
		var far_batch = batches[i]
		if not near is MultiMeshInstance3D or not far_batch is MultiMeshInstance3D:
			continue
		var piece = near.get_meta("piece","")
		if piece not in ["Roof","Cedar"] or piece != far_batch.get_meta("piece",""):
			continue
		if near.get_meta("lod",-1) != 0 or far_batch.get_meta("lod",-1) != 1:
			continue
		if near.multimesh.instance_count != far_batch.multimesh.instance_count:
			continue
		var caster := MultiMeshInstance3D.new()
		caster.multimesh = far_batch.multimesh
		caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		caster.visibility_range_end = 60
		caster.transform = far_batch.transform
		kit.add_child(caster)
		near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.set_meta("kage_shadow_ready",true)

# The campaign packs its ground scatter separately from the character meshes.
# Preserve every instance transform and the host's original material.
var petal_lod: ArrayMesh

func _petal_mesh() -> ArrayMesh:
	if petal_lod:
		return petal_lod
	var fan := SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		fan.set_normal(Vector3.UP)
		fan.add_vertex(Vector3.UP * .45)
		for edge in [i,i+1]:
			var rim := Vector3.RIGHT.rotated(Vector3.UP,-TAU*edge/8.0)
			fan.set_normal((Vector3.UP+rim*.35).normalized())
			fan.add_vertex(rim*.5)
	petal_lod = fan.commit()
	return petal_lod

func _road_lod(kit: Node, low: bool) -> void:
	if kit.name != &"CampaignArt":
		return
	for item in kit.get_parent().get_children():
		if not item is MultiMeshInstance3D or not item.visible:
			continue
		if item.has_meta("kage_paving"):
			if not low:
				item.material_override = item.get_meta("kage_paving")
				item.remove_meta("kage_paving")
			continue
		var mat := item.material_override as StandardMaterial3D
		if not mat or not item.multimesh:
			continue
		if low and item.multimesh.mesh is BoxMesh and mat.uv1_world_triplanar and mat.albedo_texture:
			item.set_meta("kage_paving",mat)
			item.material_override = _paving(mat)
			continue
		if item.has_meta("kage_scatter"):
			item.multimesh.mesh = _petal_mesh() if low else item.get_meta("kage_scatter")
		elif item.multimesh.mesh is SphereMesh and mat.albedo_color.to_html(false) == "ffb0ba":
			item.set_meta("kage_scatter",item.multimesh.mesh)
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if low:
				item.multimesh.mesh = _petal_mesh()

# The road's tiled BoxMeshes have planar tops. Reuse the host grain and colors.
var paving_variants := {}

func _paving(mat: StandardMaterial3D) -> ShaderMaterial:
	if not paving_variants.has(mat):
		var tile := ShaderMaterial.new()
		tile.shader = preload("res://integration/light/low_paving.gdshader")
		tile.set_shader_parameter("grain",mat.albedo_texture)
		tile.set_shader_parameter("tint",mat.albedo_color)
		tile.set_shader_parameter("repeats_per_meter",mat.uv1_scale.x)
		paving_variants[mat] = tile
	return paving_variants[mat]
