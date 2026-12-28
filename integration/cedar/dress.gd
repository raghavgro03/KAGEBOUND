extends RefCounted

const Kit = preload("res://integration/cedar/scenery.gd")

static func attach(parent,tint):
	Kit.prepare()
	var kit = Kit.new()
	parent.add_child(kit)
	kit.hue = Color(tint)
	return kit

static func road(game,region,id):
	preload("res://integration/cedar/campaign_art.gd").dress(region,id)
	# The road batches share materials. Defer recoloring until all have been classified.
	if id != game.land.get_child_count()-1: return
	for key in ["bba795","ad9c94","cdbba5"]:
		if game.materials.has(key):
			Kit.weather(game.materials[key])

# Replace visual children only. Static bodies, nav meshes and markers stay intact.
static func tile(region,tint):
	var kit = attach(region,tint)
	for node in region.get_children():
		if node.get_class()=="Node3D" and node!=kit and node.find_children("*","MeshInstance3D",true,false).size()>0:
			kit.home(node.position,node.rotation.y)
			node.hide()
		if not node is MeshInstance3D: continue
		var key = region.palette.find_key(node.material_override)
		var p = node.position
		match key:
			"77a24a":
				kit.put("Bamboo",Vector3(p.x,0,p.z),Vector3.ONE,p.x)
				node.hide()
			"36462c","bb874a","f3be67","827369","e7ce92":
				node.hide()
			"acdfff":
				kit.put("Ice",Vector3(p.x,0,p.z))
				node.hide()
			"bc78da":
				kit.put("Wisteria",Vector3(p.x,0,p.z+2))
				node.hide()
			"483140":
				kit.plant(Vector3(p.x,0,p.z),p.y*2)
				node.hide()
			"b83223":
				if p.x>0: kit.put("Torii",Vector3(0,0,p.z))
				node.hide()
			"333043","c13b21","282438","dfab53","965235","bd3924","592734":
				node.hide()
			"bba084":
				Kit.weather(node.material_override)
			"535364","575066":
				kit.put("Ridge",Vector3(p.x,0,p.z),node.scale*Vector3(.5,1,.5),p.x)
				node.hide()
			"eee0ce":
				node.hide()
			_:
				if key==tint and node.scale.is_equal_approx(Vector3(4,2.4,4)):
					node.hide()
	kit.put("Deck",Vector3(0,0,-19))
	kit.put("Roof",Vector3(0,-.18,-31),Vector3(2.14,2,2.08))
	for i in range(-38,40,4):
		if abs(i+19)>4 and abs(i)>2:
			kit.put("Track",Vector3(0,.044,i),Vector3.ONE,0,kit.hue)
		kit.put("Track",Vector3(i,.055,0),Vector3.ONE,PI/2,kit.hue)
	kit.regional(region.index,false)
	kit.flush()
