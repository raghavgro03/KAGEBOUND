extends SceneTree

func _initialize():
	call_deferred("run")

func capture(tag):
	if DisplayServer.get_name()=="headless":
		return
	for i in 3: await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("user://"+tag+".png")==OK)

func run():
	var game = load("res://world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.auto_run = true
	await capture("title")
	game.menu.find_children("*","Button",false,false)[0].pressed.emit()
	assert(game.state=="play")
	game.set_physics_process(false)
	game.quality(false)
	var gfx = game.visuals.gfx
	var climate = gfx.climate
	assert(game.hero.get_node("Costume").rig.has_node("KasaSocket"))
	assert(climate.lamps.size()==48)
	for i in 6: game.update_cam()
	for i in 4:
		climate.update(gfx,0,true)
		gfx._process(0)
		assert(climate.mode==i)
		assert(gfx.rain.emitting==(i<2))
		assert(climate.slate.get_shader_parameter("wet")==climate.wet)
		assert(climate.lights[0].visible)
		if i==1: assert(climate.night==1 and gfx.sun.light_energy<1)
		if i==2: assert(climate.wet==0)
		if i<3: await capture(["gold","night","dawn"][i])
		game.key(KEY_F4)
	game.quality(true)
	await capture("performance")
	assert(not climate.lens.visible)
	game.free()
	var j = load("res://journey.tscn").instantiate()
	root.add_child(j)
	current_scene = j
	j.set_physics_process(false)
	for i in 3: await physics_frame
	j.orbit()
	j.gfx.set_quality(2)
	var ev=InputEventKey.new()
	ev.keycode=KEY_F4
	ev.pressed=true
	j._input(ev)
	j.gfx.climate.update(j.gfx,0,true)
	j.gfx._process(0)
	assert(j.gfx.climate.mode==1 and j.gfx.rain.emitting)
	assert(j.champion.rig.has_node("KasaSocket"))
	await capture("journey")
	j.gfx.climate.mode=3
	j.gfx.hour=21
	j.gfx.climate.update(j.gfx,0,true)
	assert(j.gfx.climate.night==1.)
	j.gfx.hour=9
	j.gfx.climate.update(j.gfx,0,true)
	assert(j.gfx.climate.night==0.)
	print("WEATHER PASS")
	quit()
