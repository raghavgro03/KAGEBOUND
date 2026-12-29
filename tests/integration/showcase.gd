extends SceneTree

func _initialize():
	call_deferred("run")

func shot(tag,frames=2):
	for i in frames: await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	var err=image.save_jpg("user://"+tag+".jpg",.95)
	assert(err==OK)
	print(tag," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func run():
	var args=OS.get_cmdline_user_args()
	var road=load("res://world.tscn").instantiate()
	root.add_child(road)
	current_scene=road
	road.auto_run=true
	road.key(KEY_ENTER)
	road.set_physics_process(false)
	road.ui.hide()
	var gfx=road.visuals.gfx
	var actor=road.hero.get_node("Costume")
	actor.play("Idle")
	actor.player.advance(.2)
	road.update_cam()
	var climate=gfx.climate
	if "portrait" in args:
		road.cam.global_position=road.hero.position+Vector3(-1.38,1.56,-2.33)
		road.cam.look_at(road.hero.position+Vector3.UP*1.13)
		road.cam.fov=47
		for n in 8:
			road.equip(n)
			actor.player.advance(.16)
			await shot("hero%d"%n)
		quit()
		return
	if "motion" in args:
		road.cam.global_position=Vector3(5.2,1.18,5.6)
		road.cam.look_at(Vector3(0,1.1,4.7))
		road.cam.fov=44
		road.hero.rotation.y=0
		road.hero.position=Vector3(0,0,6.5)
		var view=road.cam.global_transform
		actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for i in 13:
			if i==0: road.pad.move=Vector2(0,-1); road.key(KEY_SPACE)
			if i>0: road._physics_process(.02)
			road.cam.global_transform=view
			road.cam.fov=44
			actor.player.advance(.02 if i>0 else 0.)
			await shot("step%02d"%i,1)
		quit()
		return
	if "catalog" in args:
		for n in 8:
			for e in road.foes: e.p.free()
			road.foes.clear()
			road.enter_region(n)
			road.equip(n)
			actor.player.advance(.2)
			gfx.cinematic.region=n
			gfx.field.track(road.hero.position,false,n)
			climate.mode=[0,1,3,2,2,1,2,1][n]
			climate.update(gfx,0.,true)
			gfx._process(0.)
			await shot("road%d"%n)
		quit()
		return
	await shot("arrival",4)
	road.key(KEY_T)
	await shot("wind",4)
	road.key(KEY_F10)
	await shot("ink",2)
	road.key(KEY_F10)
	for level in 4:
		road.apply_preset(level)
		for i in 4:
			climate.mode=i
			climate.update(gfx,0.,true)
			gfx._process(0.)
			await shot("preset%d-weather%d"%[level,i])
	quit()
