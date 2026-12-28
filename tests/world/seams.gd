extends SceneTree

var w
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, context: String):
	if not ok:
		failures += 1
		push_error(context)

func input(key, pressed):
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)

func cross_seam(a,b):
	var src: Vector3 = w.center(a)
	var dst: Vector3 = w.center(b)
	var axis = src.direction_to(dst)
	var p = src.lerp(dst,.5)
	var tag = "%d -> %d" % [a,b]
	var key = KEY_D if axis.x>0 else KEY_A if axis.x<0 else KEY_S if axis.z>0 else KEY_W
	# Drain previously queued perimeter bodies before relocating the capsule.
	w.set_physics_process(false)
	w.stream(p-axis*4)
	await process_frame
	await physics_frame
	w.player.position = p-axis*4+Vector3.UP*.1
	w.player.velocity = Vector3.ZERO
	w.set_physics_process(true)
	var map = w.get_world_3d().navigation_map
	var route = PackedVector3Array()
	for retry in 180:
		await physics_frame
		OS.delay_msec(3)
		if w.loaded[a].is_baking() or w.loaded[b].is_baking():
			continue
		route = NavigationServer3D.map_get_path(map,p-axis*4,p+axis*4,true)
		if route.size()>1 and route[0].distance_to(p-axis*4)<.75 and route[-1].distance_to(p+axis*4)<.75:
			break
	check(route.size()>1 and route[0].distance_to(p-axis*4)<.75 and route[-1].distance_to(p+axis*4)<.75,"nav "+tag)
	input(key,true)
	var low = INF
	for i in 98:
		await physics_frame
		low = minf(low,w.player.position.y)
	input(key,false)
	for i in 4:
		await physics_frame
	check(low>-.2 and w.player.is_on_floor(),"floor "+tag)
	check(w.current(w.player.position)==b and w.player.position.distance_to(p+axis*4)<.55,"walk "+tag)
	print("Seam ",tag," end ",w.player.position)

func run():
	w = load("res://world/explore.tscn").instantiate()
	root.add_child(w)
	var count := 0
	for a in w.GRID:
		for b in w.GRID:
			if a<b and w.center(a).distance_to(w.center(b))==80:
				await cross_seam(a,b)
				await cross_seam(b,a)
				count+=2
	check(count==24,"missing seam")
	w.set_physics_process(false)
	var nodes := -1
	for lap in 4:
		for p in [Vector3(-40,0,40),Vector3(40,0,-40),Vector3(-40,0,-40),Vector3(40,0,40),Vector3(118,0,118)]:
			w.stream(p)
			check(w.loaded.size()==(1 if p.x==118 else 4),"stream count")
			for i in 2:
				await process_frame
		while w.loaded[5].is_baking() or not w.loaded[5].scenery.pending.is_empty():
			await physics_frame
		for i in 6:
			await process_frame
		var live = w.find_children("*","Node",true,false).size()
		if nodes==-1:
			nodes=live
		check(live==nodes and w.links.is_empty(),"retained nodes or links")
		print("Burst lap ",lap+1," nodes ",live," memory bytes ",OS.get_static_memory_usage())
	if failures==0:
		print("Seams PASS")
	quit(int(failures!=0))
