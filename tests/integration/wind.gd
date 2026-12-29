extends SceneTree

func _initialize():
	call_deferred("run")

func press(game,code):
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=code
	game._input(key)

func run():
	var road=load("res://world.tscn").instantiate()
	root.add_child(road)
	current_scene=road
	road.auto_run=true
	road.key(KEY_ENTER)
	road.set_physics_process(false)
	var actor=road.hero.get_node("Costume")
	assert(is_equal_approx(actor.height_m,1.94))
	for n in 8:
		road.equip(n)
		for i in 8:
			var dir=Vector3(sin(i*PI/4),0,-cos(i*PI/4))
			actor.dash(dir,.24)
			assert(actor.player.current_animation=="Dash%d"%i)
			assert(absf(actor.player.current_animation_length/actor.player.get_playing_speed()-.24)<.001)
			actor.player.advance(.12)
			assert(actor.socket_world("Root").origin.distance_to(road.hero.position)<.001)
		for clip in ["Draw","Sheathe","Finish","Rise","Fall","Jog","Sprint","Brake"]:
			assert(actor.perform(clip,.41,.08))
		actor.play("Idle")
		actor.locomotion(5.,.016)
		assert(actor.player.current_animation=="Jog")
		actor.locomotion(9.,.016)
		assert(actor.player.current_animation=="Sprint")
		actor.locomotion(0.,.016)
		assert(actor.player.current_animation=="Brake")
	road.key(KEY_F10)
	assert(road.visuals.gfx.climate.mono)
	road.key(KEY_T)
	assert(road.visuals.gfx.field.remaining==4.)
	var p=road.hero.position
	road.key(KEY_SPACE)
	assert(road.spirit==82 and actor.player.current_animation=="Dash4")
	actor.player.advance(.07)
	var dash_time=actor.player.current_animation_position
	road.apply_preset(0)
	assert(actor.simplified and not actor.tailoring)
	road.apply_preset(2)
	assert(actor.tailoring.get_shader_parameter("orm") != null)
	assert(actor.player.current_animation=="Dash4" and actor.player.current_animation_position==dash_time)
	for i in 16: road._physics_process(1./60)
	assert(absf(road.hero.position.distance_to(p)-3.6)<.005)
	assert(road.roll==0.)
	road.free()
	var j=load("res://journey.tscn").instantiate()
	root.add_child(j)
	current_scene=j
	j.set_physics_process(false)
	assert(j.gfx.climate.mono)
	for i in 8: await physics_frame
	while j.loaded[8].is_baking(): await physics_frame
	for i in 4: await physics_frame
	press(j,KEY_T)
	assert(j.gfx.field.remaining>0.)
	press(j,KEY_SPACE)
	assert(j.evade_left>0. and j.champion.player.current_animation=="RoamDash0")
	for i in 6: j._physics_process(1./60)
	var left=j.evade_left
	press(j,KEY_SPACE)
	assert(j.evade_left==left)
	for i in 40: j._physics_process(1./60)
	assert(j.evade_left==0. and j.evade_delay==0.)
	j.panel.show()
	press(j,KEY_SPACE)
	assert(j.evade_left==0.)
	j.panel.hide()
	j.player.position=j.center(0)+Vector3(0,.05,-29)
	j.stream(j.player.position)
	for i in 4: await physics_frame
	j.command(KEY_E)
	assert(j.fight)
	press(j,KEY_SPACE)
	assert(j.hero.roll==.36 and j.champion.player.current_animation=="Dash4")
	assert(j.hero.stamina==80)
	j.end_duel(false)
	print("WIND PASS")
	quit()
