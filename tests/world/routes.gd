extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://world/explore.tscn").instantiate()
	root.add_child(scene)
	for id in [8,1,0,7,3,4,5,6,2]:
		scene.player.position = scene.center(id)+Vector3(0,.4,6)
		scene.stream(scene.player.position)
		while scene.loaded[id].is_baking():
			await physics_frame
		for i in 30:
			await physics_frame
		assert(scene.player.is_on_floor())
		var p = scene.center(id)
		var map = scene.get_world_3d().navigation_map
		for retry in 200:
			if NavigationServer3D.map_get_closest_point_owner(map,p)==scene.loaded[id].get_rid():
				break
			await create_timer(0.02).timeout
			OS.delay_msec(5)
		var path = NavigationServer3D.map_get_path(scene.get_world_3d().navigation_map,p,p+Vector3(0,0,-31),true)
		assert(path.size()>1 and path[-1].distance_to(p+Vector3(0,0,-31))<1)
		if id in [0,1,7]:
			var target = p+(Vector3(17,0,17) if id==0 else Vector3(-10,0,20))
			var route = NavigationServer3D.map_get_path(scene.get_world_3d().navigation_map,p,target,true)
			assert(route.size()>1 and route[-1].distance_to(target)<1)
		if id!=8:
			scene.player.position = p+Vector3(0,.1,-31)
			var before = scene.journey.data.stage
			scene.command(KEY_E)
			assert(scene.journey.data.stage==before) # only an interior victory grants a seal
		print("Route ",id," OK")
	scene.stream(scene.center(3))
	assert(not scene.loaded.has(2))
	quit()
