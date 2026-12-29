extends MultiMeshInstance3D

# All patches use one immutable blade mesh. Each retains its own density,
# transforms and material so streaming a neighbor cannot alter this patch.
static var shared_blades: ArrayMesh

static func blade_mesh() -> ArrayMesh:
	if shared_blades:
		return shared_blades
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var side := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 3)
		var base := side * 0.085
		for v in [-1, 1, 0]:
			blades.set_normal((Vector3.UP + side.cross(Vector3.UP) * .52).normalized())
			blades.set_uv(Vector2(0, int(v == 0)))
			blades.add_vertex(base + (side * 0.035 * v if v else Vector3.UP * 0.46 + side * 0.13))
	shared_blades = blades.commit()
	return shared_blades

func plant(points: Array[Transform3D], material: Material) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = blade_mesh()
	multimesh.instance_count = points.size()
	for i in points.size():
		multimesh.set_instance_transform(i, points[i])
	material_override = material
	extra_cull_margin = 0.6
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func configure(level: int) -> void:
	visibility_range_end = [16, 26, 42, 65][level]
	multimesh.visible_instance_count = int(multimesh.instance_count * [0.18, 0.42, 0.72, 1.0][level])
