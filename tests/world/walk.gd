extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var w = load("res://world/explore.tscn").instantiate()
	root.add_child(w)
	var d = w.journey.data
	var elder = w.loaded[8].points.filter(func(point): return point.get_meta("role","")=="elder")[0]
	var home = elder.position
	d.hour = 20
	w.tick_world(3)
	assert(elder.position!=home)
	d.hour = 8
	w.tick_world(3)
	assert(elder.position==home)
	w.player.position = Vector3(-3,.1,4)
	w.command(KEY_E)
	assert(w.focus!=null)
	w.command(KEY_1)
	assert(d.medicine==1)
	w.player.position = Vector3(9,.1,2)
	w.command(KEY_E)
	assert(d.herbs==2)
	w.player.position = Vector3(-3,.1,4)
	w.command(KEY_E)
	w.command(KEY_1)
	assert(d.medicine==2)
	w.player.position = Vector3(0,0,0)
	var event = InputEventKey.new()
	event.physical_keycode = KEY_A
	event.keycode = KEY_A
	event.pressed = true
	Input.parse_input_event(event)
	for i in 960:
		await physics_frame
		assert(w.player.position.y>-.2)
	print("Walked west to ",w.player.position)
	assert(w.current(w.player.position)==1)
	event.pressed = false
	Input.parse_input_event(event)
	for i in 6:
		await physics_frame
	var map = w.get_world_3d().navigation_map
	var route = NavigationServer3D.map_get_path(map,Vector3.ZERO,Vector3(-80,0,0),true)
	assert(route.size()>1 and route[-1].distance_to(Vector3(-80,0,0))<1)
	print("Cross-region navigation PASS")
	w.player.position = Vector3(-77,.1,-11)
	w.command(KEY_E)
	assert(d.checkpoint==1)
	w.command(KEY_M)
	w.display(.016)
	w.command(KEY_9)
	assert(w.current(w.player.position)==8)
	w.command(KEY_M)
	w.display(.016)
	w.command(KEY_2)
	assert(w.current(w.player.position)==1)
	print("Walk PASS")
	quit()
