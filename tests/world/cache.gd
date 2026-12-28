extends SceneTree

var failed := false
var active := {}

func check(ok: bool, message: String):
	if not ok:
		failed = true
		push_error(message)

func _initialize():
	run.call_deferred()

func entered(id, tile):
	check(not active.has(id) and tile.is_inside_tree(), "duplicate or detached activation")
	active[id] = tile

func leaving(id, tile):
	check(active.get(id)==tile and tile.is_inside_tree(), "unload after detach")
	active.erase(id)

func point(tile, kind):
	for marker in tile.points:
		if marker.get_meta("kind")==kind:
			return marker
	return null

func verify_space(w):
	# Wait for physics and the asynchronous navigation map to synchronize.
	var map = w.get_world_3d().navigation_map
	var good := false
	for attempt in 240:
		await physics_frame
		good = true
		for id in active:
			var origin = w.center(id)
			if active[id].is_baking():
				good = false
				break
			var target = origin+Vector3(0,0,-31)
			var route = NavigationServer3D.map_get_path(map,origin,target,true)
			if route.size()<2 or route[0].distance_to(origin)>1 or route[-1].distance_to(target)>1:
				good = false
				break
		if good:
			break
		OS.delay_msec(2)
	check(good,"sanctum path after activation "+str(active.keys()))
	var space = w.get_world_3d().direct_space_state
	for id in w.GRID:
		var center = w.center(id)
		var ray = PhysicsRayQueryParameters3D.create(center+Vector3.UP,center+Vector3.DOWN)
		var hit = space.intersect_ray(ray)
		check(hit.is_empty()==w.parked.has(id),"unexpected floor state "+str(id))

func run():
	var w = load("res://world/explore.tscn").instantiate()
	w.region_loaded.connect(entered)
	w.region_unloading.connect(leaving)
	root.add_child(w)
	w.set_physics_process(false)
	var hana = w.loaded[8]
	var npc = point(hana,"npc")
	var herb = point(hana,"herb")
	var chest = point(hana,"chest")
	check(herb.get_child(1).position.is_equal_approx(Vector3.UP*.4),"herb local offset")
	check(chest.get_child(1).position.is_equal_approx(Vector3.UP*.4),"chest local offset")
	w.journey.act("herb",8)
	w.journey.act("chest",8)
	w.tick_world(0)
	var saved = w.journey.data.duplicate(true)
	var path = w.journey.save_new(OS.get_user_data_dir())
	npc.position += Vector3.RIGHT
	for p in [Vector3(-40,0,-40),Vector3(118,0,118),Vector3(-118,0,-118),
			Vector3(40,0,40),Vector3(-118,0,118),Vector3(118,0,-118),Vector3.ZERO]:
		w.stream(p)
		await verify_space(w)
		check(active==w.loaded and active.size()+w.parked.size()==9,"tile accounting")
		check(get_nodes_in_group("kage_shrine").size()==active.size(),"inactive shrine")
		for id in w.parked:
			var tile = w.parked[id]
			check(not tile.enabled and not tile.is_visible_in_tree() and not tile.can_process(),"inactive tile still enabled")
	check(hana==w.loaded[8] and npc.position==npc.get_meta("home"),"revisit NPC reset")
	check(not herb.visible and not chest.visible,"collected item reappeared")
	check(w.journey.data==saved,"travel modified journey")
	w.journey.data.taken.clear()
	w.tick_world(0)
	check(herb.visible and chest.visible,"fresh pickup visibility")
	check(w.journey.restore(path),"restore failed")
	w.tick_world(0)
	check(not herb.visible and not chest.visible and w.journey.data==saved,"restored pickup state")
	var held = w.parked.values()
	w.free()
	for tile in held:
		check(not is_instance_valid(tile),"parked node leak")
	if not failed:
		print("Cache PASS")
	quit(int(failed))
