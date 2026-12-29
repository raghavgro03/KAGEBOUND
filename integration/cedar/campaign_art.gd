extends RefCounted

const Kit = preload("res://integration/cedar/scenery.gd")
const TINT = ["b58aca","c13e29","86a74a","a5dbea","bc5430","c68aea","dcc079","784896"]

# Call once after batch(root), before adding host-owned actors or effects.
static func dress(road: Node3D, stage: int, surfaces = null) -> Node3D:
	if stage < 0 or stage >= TINT.size():
		return null
	if road.has_node("CampaignArt"):
		return road.get_node("CampaignArt")
	Kit.prepare()
	if Kit.meshes.is_empty():
		return null
	var art = Kit.new()
	art.biome = stage
	art.name = "CampaignArt"
	art.surfaces = surfaces
	art.hue = Color(TINT[stage])
	var hidden := []
	for node in road.get_children():
		if not node is MultiMeshInstance3D or not node.visible or not node.material_override is StandardMaterial3D:
			continue
		var paint = node.material_override.albedo_color.to_html(false)
		# Keep original floor, paving, petal scatter and eclipse.
		if paint in ["809567","bba795","ad9c94","cdbba5","ffb0ba","221831","ff4961"]:
			continue
		hidden.append(node)
		node.hide()
	road.add_child(art)
	art.tree_exiting.connect(func():
		for old in hidden:
			if is_instance_valid(old):
				old.show())
	for z in [-6,-25]:
		art.put("Torii",Vector3(0,0,z),Vector3(4.7/3.0,1.16,1))
	for side in [-1,1]:
		for j in 7:
			var z = 8-6*j
			var p = Vector3(side*6.4,0,z-3)
			if stage in [0,4]:
				art.home(Vector3(side*10,0,z),-side*PI/2)
			if stage in [0,5]:
				art.plant(p,4.8+1.15*sin(j*side))
			elif stage == 3:
				art.put("Ice",p)
			elif stage != 2:
				art.put("Lamp",p)
			art.put("Ridge",Vector3(side*(28+sin(j)*6),0,z),Vector3(12,25+10*cos(j),8),j)
			art.put("Sedge",Vector3(side*5.4,0,z),Vector3.ONE*1.48,j,art.hue)
	for tier in 4:
		var scale_by = Vector3(1.82-tier*.29,.85,1.21-tier*.09)
		var p = Vector3(17,2.7*tier,-34)
		art.put("Cedar",p,scale_by)
		art.put("Roof",p,scale_by)
	art.regional(stage,true)
	art.flush()
	return art
