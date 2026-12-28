extends SceneTree

# One warmup lap and three measured laps. Each sample ends on a rendered frame.
func _initialize():
	run.call_deferred()

func run():
	var args = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	if not args.is_empty():
		set_meta("cedar_cell",int(args[0]))
	root.content_scale_size = Vector2i.ZERO
	var w = load("res://world/explore.tscn").instantiate()
	root.add_child(w)
	w.set_physics_process(false)
	for id in [8,0]:
		var p = w.center(id)
		w.stream(p)
		while w.loaded[id].is_baking() or not w.loaded[id].scenery.pending.is_empty():
			await process_frame
		for i in 3:
			await RenderingServer.frame_post_draw
		for lap in 4:
			var last = Time.get_ticks_usec()
			for z in [31,25,20,15,10,6,2,-3,-7,-12]:
				w.camera.global_position = p+Vector3(0,1.75,z)
				w.camera.look_at(p+Vector3(0,2.3,z-14))
				await RenderingServer.frame_post_draw
				var now = Time.get_ticks_usec()
				if lap:
					print("FRAME ",id," ",lap," ",z," ",now-last," ",
						root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," ",
						root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
				last = now
		var frame = root.get_texture().get_image()
		if frame.get_size()!=Vector2i(1920,1080):
			push_error(str(frame.get_size()))
			quit(2)
			return
		frame.save_jpg("user://profile-%d.jpg" % id,.94)
	print("Profile PASS ",OS.get_user_data_dir())
	quit()
