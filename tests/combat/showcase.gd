extends SceneTree
# Optional read-only integration fixtures. Run only in a disposable project.
var args := OS.get_cmdline_user_args()
var recording := "--record" in args
var before := "--before" in args
var arena
var hero
var foe
var fx
var m
var samples := []
var outcomes := []

func _initialize():
	run.call_deferred()

func setup():
	seed(27)
	arena = preload("res://tests/combat/arena.tscn").instantiate()
	arena.set_meta("automated",true)
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.tips.hide()
	m = arena.manager
	m.set_physics_process(false)
	hero = arena.hero
	foe = arena.boss
	foe.brain = null
	hero.body.position.z = 0
	foe.body.position.z = -1.85
	foe.face(hero.body.position)
	arena.feedback.free()
	var path = "res://integration/combat/feedback.gd" if before else "res://combat/feedback.gd"
	fx = load(path).new()
	m.add_child(fx)
	fx.bind(m)
	arena.feedback = fx
	for a in [hero,foe]:
		a.body.get_child(0).free()
		var model = load("res://integration/cast/actor.gd").new()
		a.body.add_child(model)
		model.rotation.y = PI
		if not model.equip(a.id,true):
			quit(2)
			return
		fx.register(a,model,model)
		model.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	m.contact_confirmed.connect(func(e): outcomes.append(e.outcome))
	fx.set_process(false)

func heavy():
	foe.move = "crush"
	foe.hits.clear()
	foe.age = 0
	foe.startup = 0.36
	foe.duration = 0.82
	foe.power = 32
	foe.zones = [m.Tactics.circle(hero.body.position,1.2)]
	m.animation_requested.emit(foe,"crush")

func step(frame):
	match frame:
		0,7,19: m.act(hero,"light")
		40,78,111: heavy()
		48,79: m.act(hero,"block")
		52:
			m.act(hero,"release")
			m.act(hero,"counter")
		92: m.act(hero,"release")
		119: m.act(hero,"dodge",Vector3.RIGHT)
	m.advance(1.0/30)
	fx._process(1.0/30)
	for v in fx.views.values(): v.anim.player.advance(1.0/30)

func run():
	if "--rig-check" in args:
		setup()
		verify_rig()
		return
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	setup()
	for i in 12: await RenderingServer.frame_post_draw
	print("Display ",root.size," GPU ",RenderingServer.get_video_adapter_name())
	var stamp = Time.get_ticks_usec()
	for frame in 138:
		step(frame)
		await RenderingServer.frame_post_draw
		var now = Time.get_ticks_usec()
		samples.append(float(now-stamp)/1000)
		stamp = now
		if recording:
			var path = "user://%s%03d.png" % ["before" if before else "after",frame]
			if root.get_texture().get_image().save_png(path) != OK:
				quit(3)
				return
	if not recording:
		samples.sort()
		var mean = samples.reduce(func(x,y): return x+y,0.0)/samples.size()
		print("wall ms mean %.2f p50 %.2f p95 %.2f fps %.2f" % [mean,samples[69],samples[131],1000/mean])
	print(outcomes)
	arena.free()
	quit(int(outcomes != ["hit","hit","hit","parry","hit","block"]))

func verify_rig():
	var errors := 0
	var actor = fx.views[hero].anim
	var enemy = fx.views[foe].anim
	var travel := [0.0,0.0,0.0]
	var last = actor.socket_world("Tip").origin
	for i in 35:
		step(i)
		var tip = actor.socket_world("Tip").origin
		var link = int(i/12)
		var v = fx.views[hero]
		if i%12 == 3 and v.clip != "Cut%d" % (link+1): errors += 1
		if not v.trail.is_empty() and v.trail.back().age == hero.age:
			travel[link] += tip.distance_to(last)
			if v.trail.back().end.distance_to(tip) > 0.001: errors += 1
		last = tip
	print("Tip travel during trails ",travel)
	for d in travel:
		if d < 0.2: errors += 1
	fx.unregister(hero)
	if actor.player.speed_scale != 1: errors += 1
	fx.register(hero,actor,actor)
	hero.hp = 1
	foe.power = 30
	m.resolve(foe,hero)
	if actor.player.speed_scale != 1 or enemy.player.speed_scale != 1: errors += 1
	arena.free()
	print("Rig failures ",errors)
	quit(int(errors > 0))
