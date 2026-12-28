extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var w = load("res://world/explore.tscn").instantiate()
	root.add_child(w)
	var origin = w.center(0)
	w.player.position = origin+Vector3(0,.1,8)
	w.stream(w.player.position)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_W
	event.keycode = KEY_W
	event.pressed = true
	Input.parse_input_event(event)
	var bound = false
	var shots = [4,-9,-18,-25]
	var views = "--views" in OS.get_cmdline_user_args()
	for i in 470:
		await physics_frame
		var local = w.player.position-origin
		if views and not shots.is_empty() and local.z < shots.front():
			var target = shots.pop_front()
			RenderingServer.frame_post_draw.connect(func():
				assert(root.get_texture().get_image().save_jpg("user://walk-%s.jpg" % target,.93)==OK)
			,CONNECT_ONE_SHOT)
		assert(abs(local.x)<.01 and local.y>-.2)
		if not bound and local.z<=-10.95:
			w.command(KEY_E)
			assert(w.journey.data.checkpoint==0)
			bound = true
	event.pressed = false
	Input.parse_input_event(event)
	assert(bound and w.player.position.distance_to(origin+Vector3(0,0,-31))<1)
	w.command(KEY_E)
	assert(w.journey.data.stage==1)
	print("Forest crossing PASS")
	quit()
