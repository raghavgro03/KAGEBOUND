extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://world/explore.tscn").instantiate()
	root.add_child(scene)
	for id in [8,1,0]:
		scene.player.position = scene.center(id)+Vector3(0,.4,6)
		scene.stream(scene.player.position)
		while scene.loaded[id].is_baking():
			await physics_frame
		for i in 30:
			await physics_frame
		assert(scene.player.is_on_floor())
		var p = scene.center(id)
		var path = NavigationServer3D.map_get_path(scene.get_world_3d().navigation_map,p,p+Vector3(0,0,-31),true)
		assert(path.size()>1 and path[-1].distance_to(p+Vector3(0,0,-31))<1)
		print("Route ",id," OK")
	assert(not scene.loaded.has(8) or scene.loaded.size()<=4)
	quit()
