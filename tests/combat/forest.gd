extends SceneTree

var scene = preload("res://tests/combat/arena.tscn")
var failures := 0

func _initialize():
	run.call_deferred()

func verify(ok, text):
	if not ok:
		failures += 1
		printerr("FAIL ",text)

func capture(tag):
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://"+tag+".png")

func run():
	for round_id in 2:
		var arena = scene.instantiate()
		arena.set_meta("automated",true)
		root.add_child(arena)
		var m = arena.manager
		var fx = arena.feedback
		var hero = arena.hero
		var foe = arena.boss
		var animator = fx.views[hero].anim
		var reference = "--reference" in OS.get_cmdline_user_args()
		if reference: verify(animator != null and fx.views[foe].anim != null,"loaded both rigs")
		var phases = []
		fx.clip_phase.connect(func(actor,action,phase,t):
			if actor == hero and action == "light":
				phases.append(phase)
				if phase == "contact": verify(is_equal_approx(t,0.5),"contact marker"))
		var outcomes = []
		m.contact_confirmed.connect(func(e): outcomes.append(e.outcome))
		var blocked = false
		var walk = InputEventKey.new()
		walk.keycode = KEY_W
		walk.pressed = true
		Input.parse_input_event(walk)
		for frame in 180:
			await physics_frame
			if walk.pressed and hero.body.position.distance_to(foe.body.position) < 2.1:
				walk.pressed = false
				Input.parse_input_event(walk)
			if foe.move != "" and foe.startup-foe.age < 0.11 and not blocked:
				blocked = m.act(hero,"block")
			if not outcomes.is_empty(): break
		verify(outcomes == ["parry"],"opening parry")
		if animator: verify(animator.player.current_animation == "PerfectParry","deflection clip")
		verify(fx.sparks.size() == 19,"parry sparks")
		if round_id == 0:
			for i in 3: await physics_frame
			await capture("deflect")
		paused = true
		var hold = fx.views[foe].hold
		await process_frame
		await process_frame
		verify(fx.views[foe].hold == hold,"paused envelope")
		paused = false
		m.act(hero,"release")
		m.act(hero,"light")
		for i in 10: await physics_frame
		verify(outcomes == ["parry","hit"],"return cut")
		verify(fx.views[hero].trail.size() > 0,"blade ribbon")
		if animator:
			var player = animator.player
			verify(player.current_animation == "Light" and is_equal_approx(player.current_animation_position/player.current_animation_length,0.5),"held blade")
		if round_id == 0: await capture("return-cut")
		for i in 24: await physics_frame
		verify(phases == ["windup","contact","recovery"],"clip phases")
		verify(fx.sparks.is_empty() and fx.views[hero].trail.is_empty(),"expired FX")
		if animator: verify(animator.player.speed_scale == 1.0,"restore local speed")
		var ref = weakref(fx)
		arena.free()
		verify(ref.get_ref() == null,"reload teardown")
	print("Forest sequence failures ",failures)
	quit(int(failures > 0))
