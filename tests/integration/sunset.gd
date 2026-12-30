extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var j = load("res://journey.tscn").instantiate()
	root.add_child(j)
	current_scene = j
	for i in 6: await physics_frame
	j.player.position = j.center(0)+Vector3(0,.05,-29)
	j.stream(j.player.position)
	for i in 8: await physics_frame
	var before = j.gfx.env.adjustment_contrast
	j.command(KEY_E)
	assert(j.sunset and j.enemy.id=="Kuroha")
	assert(j.sunset.eye.get_viewport()!=root and root.get_camera_3d()==j.camera)
	var count := 0
	var post := 0
	var finish := false
	while count<600:
		await RenderingServer.frame_post_draw
		if "record" in OS.get_cmdline_user_args():
			var image = root.get_texture().get_image()
			assert(image.save_png("user://cut%04d.png"%count)==OK)
		count += 1
		if not j.fight:
			finish = finish or is_instance_valid(j.ending)
			post += 1
			if post>=32: break
			continue
		var hero = j.hero
		var enemy = j.enemy
		var gap = enemy.body.position-j.player.position
		if gap.length()>1.6 and hero.stun<=0 and hero.roll<=0:
			hero.translate_by(gap.normalized()*(2.0 if hero.move!="" else 5.0)/30)
		var danger = enemy.move!="" and enemy.age<enemy.startup
		if danger and enemy.startup-enemy.age<.12: j.fight.act(hero,"block")
		elif hero.guard: j.fight.act(hero,"release")
		if enemy.ward<=0 and not hero.guard and (not danger or enemy.startup-enemy.age>.5):
			if hero.counter>0: j.fight.act(hero,"counter")
			elif hero.charge>=100: j.fight.act(hero,"ultimate")
			elif hero.cooldown<=0 and hero.stamina>=52: j.fight.act(hero,"skill")
			elif hero.stamina>32 and gap.length()<2.1: j.fight.act(hero,"light")
	assert(j.journey.data.stage==1 and finish and not is_instance_valid(j.ending))
	assert(j.sunset==null and is_equal_approx(before,j.gfx.env.adjustment_contrast))
	assert(j.find_children("*","Camera3D",true,false).size()==1)
	print("SUNSET PASS ",count)
	quit()
