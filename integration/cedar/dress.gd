extends RefCounted

const Kit = preload("res://integration/cedar/scenery.gd")

static func attach(parent,tint):
	Kit.prepare()
	var kit = Kit.new()
	parent.add_child(kit)
	kit.hue = Color(tint)
	return kit

# Preserve the production road's seeded placements and its scripted boundaries.
static func road(game,region,id):
	var kit = attach(region,game.paints[id])
	for batch in region.get_children():
		if not batch is MultiMeshInstance3D:
			continue
		var key = game.materials.find_key(batch.material_override)
		match key:
			"382a36","402738","e4b785","616483","b83325":
				for i in batch.multimesh.instance_count:
					var t = batch.multimesh.get_instance_transform(i)
					var p = t.origin
					var height = t.basis.y.length()
					p.y = 0
					match key:
						"382a36","402738":
							kit.plant(p,maxf(4.6,height))
						"e4b785":
							kit.home(p,-sign(p.x)*PI/2)
						"616483":
							kit.put("Ridge",p,Vector3(11,height*.55,10),i)
						"b83325":
							if p.x>0: kit.put("Torii",p*Vector3.BACK,Vector3(4.7/3,1.15,1))
				batch.hide()
			"522f35","293049","e37f9a","f9a2af","ffd1cc","be3724","282337":
				batch.hide()
			"bba795","ad9c94","cdbba5":
				Kit.weather(batch.material_override)
			_:
				if id in [0,5] and key==game.paints[id]:
					batch.hide()
	kit.flush()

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
	kit.flush()
