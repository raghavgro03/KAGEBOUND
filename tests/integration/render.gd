extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var args = OS.get_cmdline_user_args()
	var scene = load("res://world.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	scene.auto_run = true
	scene.key(KEY_ENTER)
	scene.set_physics_process(false)
	scene.quality("low" in args)
	for i in 8:
		await RenderingServer.frame_post_draw
	await shot("road")
	if "bench" in args:
		var times = []
		var previous = Time.get_ticks_usec()
		for i in 30:
			scene.yaw = .24*sin(i*.1)
			scene.update_cam()
			await RenderingServer.frame_post_draw
			var now = Time.get_ticks_usec()
			times.append((now-previous)*.001)
			previous = now
		times.sort()
		preload("res://tests/integration/stats.gd").report(times,root)
		print("Final frame calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		print("SIZE ",root.size," p50 ",times[14]," p95 ",times[28]," max ",times[-1]," >33ms ",times.filter(func(x):return x>33.33).size()," fps ",30000.0/times.reduce(func(a,b):return a+b)," peak static ",OS.get_static_memory_peak_usage())
		quit()
		return
	scene.free()
	var j = load("res://journey.tscn").instantiate()
	root.add_child(j)
	current_scene = j
	j.set_physics_process(false)
	for i in 3: await physics_frame
	j.orbit()
	j.journey.save_new()
	for i in 5:
		await RenderingServer.frame_post_draw
	await shot("hana")
	j.player.position=j.center(0)+Vector3(0,.05,-29)
	j.stream(j.player.position)
	for i in 4:
		await physics_frame
	j.command(KEY_E)
	j.player.position=j.enemy.body.position+Vector3.BACK*2
	for i in 16:
		j._physics_process(1.0/60)
	await shot("forest")
	if "clip" in args:
		for i in 60:
			if i in [0,7,17]: j.fight.act(j.hero,"light")
			j._physics_process(1.0/30)
			await shot("frame%03d"%i)
	quit()

func shot(tag):
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	assert(image.save_png("user://"+tag+".png")==OK)
