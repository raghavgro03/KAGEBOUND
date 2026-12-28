extends SceneTree
# Run in a disposable combined build. Measure completed frame wall times, no FPS override.
func _initialize():
	run.call_deferred()

func run():
	var host = load("res://journey.tscn").instantiate()
	root.add_child(host)
	current_scene = host
	host.set_physics_process(false)
	host.gfx.set_quality(2)
	host.champion.equip("Ren",false)
	host.player.position = host.center(0)+Vector3(0,.05,-29)
	host.stream(host.player.position)
	for i in 4:
		await physics_frame
	host.command(KEY_E)
	if not host.fight or host.enemy.id!="Kuroha" or root.size!=Vector2i(1920,1080):
		push_error("Expected 1080p Lost Souls duel")
		quit(1)
		return
	host.player.position = host.enemy.body.position+Vector3.BACK*1.85
	host.enemy.body.look_at(host.player.global_position,Vector3.UP)
	host.player.look_at(host.enemy.body.global_position,Vector3.UP)
	var pivot: Vector3 = host.player.position+Vector3(0,1,-.92)
	var ms := []
	var calls := []
	var prim := []
	for actor in [host.champion,host.guardian]:
		actor.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		actor.player.stop()
		actor.player.play("Cut1" if actor==host.champion else "Parry",0)
		actor.player.advance(0)
	print("Route ",root.size," scale ",root.scaling_3d_scale," device ",RenderingServer.get_video_adapter_name())
	for i in range(-10,30):
		var t := float(maxi(0,i))/30.0
		var start := Time.get_ticks_usec()
		host.camera.global_position=pivot+Vector3(-3.7,.35,-1.12).rotated(Vector3.UP,.55*sin(t*TAU))
		host.camera.look_at(pivot)
		for actor in [host.champion,host.guardian]:
			actor.player.seek(actor.player.current_animation_length*t,true)
		await RenderingServer.frame_post_draw
		if i>=0:
			ms.append((Time.get_ticks_usec()-start)*.001)
			calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			prim.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	ms.sort()
	calls.sort()
	prim.sort()
	print("BENCH ",JSON.stringify({"frames":ms.size(),"p50":ms[14],"p95":ms[28],"max":ms[-1],"fps":30000.0/ms.reduce(func(a,b):return a+b),"missed":ms.filter(func(x):return x>16.67).size(),"calls":calls[14],"primitives":prim[14],"texture_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)}))
	for clip in ["Cut1","Cut2","Cut3"]:
		host.champion.player.play(clip,0)
		host.champion.player.advance(0)
		host.champion.player.seek(host.champion.player.current_animation_length*.5,true)
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("user://"+clip+".png")!=OK:
			quit(2)
			return
	quit()
