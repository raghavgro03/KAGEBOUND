extends SceneTree

const FILE = "res://tests/world/layout.json"

func _initialize():
	run.call_deferred()

func run():
	var args = OS.get_cmdline_user_args()
	var capture = "--capture" in args
	var start = Time.get_ticks_usec()
	var scene = load("res://world/explore.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.player.set_physics_process(false)
	var record = {"spawn":str(scene.player.transform)}
	print("Hana ready us ",Time.get_ticks_usec()-start)
	for id in [8,1,0,7,3,4,5,6,2]:
		var p = scene.center(id)
		start = Time.get_ticks_usec()
		scene.stream(p)
		print(id," stream us ",Time.get_ticks_usec()-start)
		var tile = scene.loaded[id]
		var rows = [str(tile.transform)]
		for point in tile.points:
			rows.append(str(point.get_meta("kind"),point.get_meta("title"),point.transform))
		var boxes = []
		for c in tile.find_children("*","CollisionShape3D",true,false):
			boxes.append(str(c.global_transform,c.shape.size if c.shape is BoxShape3D else c.shape.get_faces()))
		rows.append([boxes.size(),str(boxes).sha256_text()])
		record[str(id)] = rows
		while tile.is_baking():
			await physics_frame
		while not tile.scenery.pending.is_empty():
			await process_frame
		assert(tile.scenery.batches.is_empty())
		assert(tile.scenery.get_child_count() > 10)
		print(id," max deferred slice us ",tile.scenery.max_batch_us)
		if capture:
			for i in 2:
				await process_frame
			var views = [[Vector3(0,1.7,8),Vector3(0,2,-10)]]
			if id == 0:
				views.append([Vector3(0,2,-13),Vector3(12,3,-23)])
			for v in views.size():
				scene.camera.global_position = p+views[v][0]
				scene.camera.look_at(p+views[v][1])
				var t = Time.get_ticks_usec()
				await process_frame
				await RenderingServer.frame_post_draw
				print("view latency us ",Time.get_ticks_usec()-t)
				var image = root.get_texture().get_image()
				assert(image.save_jpg("user://%d-%d.jpg" % [id,v],.93) == OK)
				print("view ",id," ",v," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	if "--baseline" in args and not FileAccess.file_exists(FILE):
		FileAccess.open(FILE,FileAccess.WRITE).store_string(JSON.stringify(record,"  "))
	elif FileAccess.get_file_as_string(FILE) != JSON.stringify(record,"  "):
		push_error("Layout differs")
		quit(1)
		return
	print("Layout PASS ",OS.get_user_data_dir())
	quit()
