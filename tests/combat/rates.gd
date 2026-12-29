extends SceneTree

const Manager = preload("res://combat/combat_manager.gd")
const Feedback = preload("res://combat/feedback.gd")
var failures := 0
var elapsed := 0
var log_events := []
var cues := 0
var m
var fx
var hero
var foe

func _initialize():
	run.call_deferred()

func check(value,label):
	if not value:
		failures += 1
		printerr("FAIL ",label)

func spawn(z):
	var body = Node3D.new()
	m.add_child(body)
	body.position.z = z
	body.add_child(Node3D.new())
	return body

func setup(enabled, boss = ""):
	if is_instance_valid(m): m.free()
	m = Manager.new()
	root.add_child(m)
	m.set_physics_process(false)
	hero = m.attach(spawn(0),"Akio")
	foe = m.enemy(spawn(-1.7),boss,[],1,240 + Manager.Tactics.BOOK.keys().find(boss)*20) if boss != "" else m.attach(spawn(-1.7),"Dummy",true)
	m.switch_target(hero)
	log_events = []
	elapsed = 0
	cues = 0
	m.contact_confirmed.connect(func(e):
		log_events.append([elapsed,e.action,e.outcome,e.amount,hero.hp,foe.hp])
		check(e.direction.is_normalized() and e.position.is_finite() and e.intensity > 0,"contact vector"))
	fx = null
	if enabled:
		fx = Feedback.new()
		m.add_child(fx)
		fx.bind(m)
		fx.set_process(false)
		fx.camera_impact.connect(func(_n,_e): cues += 1)
		for a in m.fighters: fx.register(a,a.body.get_child(0))

func tick(hz):
	if paused: return
	elapsed += 1
	m.advance(1.0/hz)
	if fx: fx._process(1.0/hz)

func play(hz,enabled,boss):
	setup(enabled,boss)
	for frame in hz*60:
		if m.finished: break
		if foe.move != "" and foe.age < foe.startup and foe.startup-foe.age < 0.09:
			m.act(hero,"block")
		elif hero.guard: m.act(hero,"release")
		if foe.ward <= 0 and not hero.guard:
			if hero.counter > 0: m.act(hero,"counter")
			elif hero.charge >= 100: m.act(hero,"ultimate")
			elif hero.cooldown <= 0: m.act(hero,"skill")
			elif hero.stamina > 45: m.act(hero,"light")
		tick(hz)
	if enabled: check(cues == log_events.size(),boss+" cues")
	check(m.finished,boss+" resolved")
	return [hero.hp,foe.hp,elapsed,log_events]

func chain(hz,enabled):
	setup(enabled)
	m.attach(spawn(-1.6),"Second",true)
	for i in hz*2:
		if i in [0,hz/5,hz*3/5]: check(m.act(hero,"light"),"queued")
		tick(hz)
	check(foe.hp == 37 and log_events.size() == 6,"two targets")
	if enabled: check(cues == 6,"camera")
	return log_events

func edges(hz):
	setup(true)
	foe.ward = 1
	m.act(hero,"light")
	for i in hz/2: tick(hz)
	check(cues == 0 and foe.hp == 100,"ward")
	foe.ward = 0
	m.act(hero,"heavy")
	tick(hz)
	m.stagger(hero,0.5)
	for i in hz: tick(hz)
	check(cues == 0 and fx.views[hero].action == "","interrupt")
	m.act(hero,"light")
	while elapsed < 2*hz and cues == 0: tick(hz)
	fx.views[hero].hold = fx.stop_max
	fx._impact({"attacker":hero,"target":foe,"direction":Vector3.FORWARD,"position":Vector3.ZERO,"intensity":0.4,"outcome":"block","action":"light"})
	check(fx.views[hero].hold == fx.stop_max,"block shortened overlapping impact")
	var hold = fx.views[hero].hold
	paused = true
	check(not m.can_process() and not fx.can_process(),"pause inheritance")
	tick(hz)
	paused = false
	check(hold > 0 and fx.views[hero].hold == hold,"paused contact")
	fx.unregister(hero)
	check(not fx.views.has(hero),"retreat")
	var ref = weakref(fx)
	m.free()
	check(ref.get_ref() == null,"teardown")

func wall():
	setup(true)
	var cover = StaticBody3D.new()
	cover.collision_layer = 8
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(2,3,0.2)
	cover.add_child(shape)
	m.add_child(cover)
	cover.position.z = -0.85
	m.obstacle_mask = 8
	await physics_frame
	await physics_frame
	m.act(hero,"light")
	for i in 30: tick(60)
	check(cues == 0 and foe.hp == 100 and hero.target == null,"wall")

func run():
	await wall()
	cleanup_checks()
	for hz in [30,60,120]:
		var cuts = chain(hz,false)
		check(cuts == chain(hz,true),"chain parity")
		print(hz," Hz combo HP ",foe.hp," events ",cuts.size()," frames ",[cuts[0][0],cuts[2][0],cuts[4][0]])
		edges(hz)
		for boss in Manager.Tactics.BOOK:
			var before = play(hz,false,boss)
			check(before == play(hz,true,boss),boss+" timing and health")
			print(hz," ",boss," HP ",hero.hp,"/",foe.hp," events ",cues," frames ",elapsed)
	m.free()
	print("Rate failures ",failures)
	quit(int(failures > 0))

func cleanup_checks():
	setup(true)
	for i in 8:
		fx._shower(Vector3.ZERO,Vector3.UP,19,Color.WHITE)
	check(fx.sparks.size() == 48 and fx.spare.is_empty(),"bounded effects")
	fx._process(0.3)
	check(fx.sparks.is_empty() and fx.spare.size() == 48,"pool return")
	m.act(hero,"light")
	for i in 10: tick(60)
	check(m.act(hero,"heavy"),"queued before interruption")
	m.stagger(hero,0.45)
	for i in 60: tick(60)
	check(log_events.size() == 1 and hero.queued == "" and fx.views[hero].trail.is_empty(),"cancel buffered heavy")
	setup(true)
	foe.hp = 1
	m.act(hero,"light")
	for i in 10: tick(60)
	check(m.finished and fx.views.is_empty() and cues == 1,"victory cleanup")
	setup(true)
	hero.hp = 1
	foe.power = 50
	m.resolve(foe,hero)
	check(fx.views.is_empty() and cues == 1,"death cleanup")
