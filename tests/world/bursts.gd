extends SceneTree

# Uncapped wall time from the preceding frame_post_draw. Include the
# streaming calls and the following frame to catch deferred tile work.
func _initialize():
	run.call_deferred()

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.content_scale_size = Vector2i.ZERO
	var w = load("res://world/explore.tscn").instantiate()
	root.add_child(w)
	w.set_physics_process(false)
	for i in 3:
		await RenderingServer.frame_post_draw
	for lap in 4:
		var slowest := 0
		var longest := 0
		var last = Time.get_ticks_usec()
		for p in [Vector3(-40,0,40),Vector3(40,0,-40),Vector3(-40,0,-40),Vector3(40,0,40),Vector3(118,0,118)]:
			w.player.position=p
			var start = Time.get_ticks_usec()
			w.stream(p)
			longest=maxi(longest,Time.get_ticks_usec()-start)
			for i in 2:
				await RenderingServer.frame_post_draw
				var now=Time.get_ticks_usec()
				slowest=maxi(slowest,now-last)
				last=now
		print("BURST ",lap+1," stream_us ",longest," frame_us ",slowest," bytes ",OS.get_static_memory_usage())
	print("Bursts PASS")
	quit()
