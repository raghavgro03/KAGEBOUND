extends SceneTree

const Manager = preload("res://combat/combat_manager.gd")
var m
var hero
var foe
var failures := 0
var checks := 0
var wins := 0
var deaths := 0

func _initialize():
	run.call_deferred()

func check(ok, label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func spawn(id, pos, enemy):
	var body = Node3D.new()
	m.add_child(body)
	body.position = pos
	return m.attach(body,id,enemy)

func setup(id = "Ren"):
	if is_instance_valid(m): m.free()
	m = Manager.new()
	root.add_child(m)
	m.victory.connect(func(_hero): wins += 1)
	m.died.connect(func(_actor): deaths += 1)
	hero = spawn(id,Vector3.ZERO,false)
	foe = spawn("Scout",Vector3.FORWARD * 2,true)

func incoming():
	foe.move = "cut"
	foe.age = 0
	foe.startup = 0.05
	foe.duration = 0.3
	foe.hits.clear()
	foe.power = 20
	foe.zones = [{"center":Vector3.ZERO,"outer":3,"inner":0}]
	m.advance(0.06)

func run():
	setup()
	var rear = spawn("Scout",Vector3.BACK * 3,true)
	check(m.switch_target(hero) == foe and m.switch_target(hero) == rear,"lock")
	m.switch_target(hero,0)
	m.act(hero,"light")
	m.advance(0.11)
	check(foe.hp == 100,"startup")
	m.advance(0.02)
	m.advance(0.03)
	check(foe.hp == 84 and rear.hp == 100,"one frontal hit")
	m.act(hero,"heavy")
	m.advance(0.24)
	m.advance(0.37)
	check(foe.hp == 44,"heavy chain")
	setup()
	m.act(hero,"block")
	incoming()
	check(hero.hp == 100 and foe.stun > 0,"parry")
	check(m.act(hero,"counter"),"counter window")
	m.advance(0.1)
	check(foe.hp == 50,"riposte")
	setup()
	m.act(hero,"block")
	m.advance(0.2)
	incoming()
	check(hero.hp == 100 and hero.posture > 0,"block")
	hero.stamina = 1
	incoming()
	check(hero.stun > 0 and hero.hp == 80,"guard break")
	setup()
	m.act(hero,"dodge")
	incoming()
	check(hero.hp == 100 and hero.body.position.z > 0,"dodge")
	for id in Manager.Elements.NAMES:
		for action in ["skill","ultimate"]:
			setup(id)
			hero.hp = 30
			hero.charge = 100 if action == "ultimate" else 0
			check(m.act(hero,action),id + action)
			m.advance(0.5)
			check(foe.hp < 100 and (action != "ultimate" or hero.hp > 30),id + " effect")
	setup()
	hero.hp = 1
	incoming()
	check(m.finished and hero.hp == 0 and deaths > 0,"death")
	test_ai()
	test_edges()
	test_arena()
	test_final()
	print(checks," checks, ",failures," failures")
	quit(int(failures > 0))

func test_ai():
	setup()
	foe.brain = Manager.Tactics.new(foe,[Vector3.RIGHT * 4],1)
	hero.body.position.z = 6
	m.advance(0.1)
	check(foe.brain.state == "patrol" and foe.body.position.x > 0,"blind patrol")
	foe.face(hero.body.position)
	m.advance(0.1)
	check(foe.brain.state == "pursuit","pursuit")
	hero.body.position.z = 30
	m.advance(0.1)
	check(foe.brain.state == "search","memory")
	m.advance(2.1)
	check(foe.brain.state == "patrol","forget")
	hero.body.position = foe.body.position + Vector3.BACK
	m.advance(0.01)
	check(foe.move == "cut" and hero.hp == 100,"warning")
	m.advance(0.73)
	check(hero.hp == 88,"AI hit")
	for id in Manager.Tactics.BOOK:
		setup("Akio")
		m.detach(foe)
		var forms = Manager.Tactics.BOOK[id]
		var phases = []
		m.boss_phase_changed.connect(func(_a,p,_f): phases.append(p))
		foe = m.enemy(foe.body,id,[],1.0,60.0)
		var previous = wins
		for phase in range(1,forms.size()):
			check(foe.phase == phase and phases.size() == phase,id + " form")
			for move in forms[phase][1].split(" "):
				foe.stun = 0
				foe.brain.delay = 0
				m.advance(0.01)
				check(foe.move == move and not foe.zones.is_empty(),id + move)
				foe.cancel()
			foe.ward = 0
			foe.brain.delay = 5
			hero.charge = 100
			m.act(hero,"ultimate")
			m.advance(0.46)
			if phase < forms.size()-1:
				check(foe.hp > 0 and foe.ward > 0 and not m.finished,id + " transition")
				m.advance(0.5)
		check(foe.hp == 0 and wins == previous + 1,id + " victory")

func test_edges():
	setup()
	m.act(hero,"light")
	foe.body.position.x = 0.71
	check(not m.overlaps(hero,foe),"blade lateral miss")
	foe.body.position.x = 0.69
	check(m.overlaps(hero,foe),"blade edge hit")
	foe.body.position.y = 2
	check(not m.overlaps(hero,foe),"height miss")
	foe.body.position.y = 0
	foe.zones = [Manager.Tactics.circle(Vector3.ZERO,4,2)]
	check(not m.overlaps(foe,hero),"ring safe center")
	hero.body.position.x = 3
	check(m.overlaps(foe,hero),"ring impact")
	setup()
	hero.stamina = 10
	check(not m.act(hero,"heavy"),"cost")
	check(not m.act(hero,"ultimate") and not m.act(hero,"counter"),"gates")
	setup()
	for i in 3:
		if i == 0: m.act(hero,"light")
		m.advance(0.14)
		check(m.act(hero,"light") == (i < 2),"three link limit")
		m.advance(0.25)
	check(foe.hp == 37 and hero.chain == 0,"finisher")
	for level in [0.5,2.0]:
		setup()
		foe.brain = Manager.Tactics.new(foe,[],level)
		foe.brain.delay = 0
		m.advance(0.01)
		check(foe.power == 12*level and is_equal_approx(foe.startup,0.72/sqrt(level)),"scaling")
	for id in Manager.Elements.NAMES:
		setup(id)
		hero.hp = 25
		hero.posture = 45
		m.act(hero,"skill")
		m.advance(0.21)
		match id:
			"Ren": check(foe.posture > 50,"Storm")
			"Aya": check(hero.hp == 37,"Tide")
			"Goro": check(foe.hp == 38,"Ember")
			"Sora": check(foe.body.position.z < -3 and hero.stamina == 80,"Wind")
			"Yuki": check(foe.stun > 1,"Frost")
			"Daichi": check(hero.ward > 2,"Stone")
			"Hana": check(hero.hp == 45 and hero.posture == 0,"Bloom")
			"Akio": check(hero.charge == 25,"Light")
	for id in Manager.Tactics.BOOK:
		var weakness = Manager.Tactics.BOOK[id][0]
		setup(Manager.Elements.NAMES.find_key(weakness))
		m.detach(foe)
		foe = m.enemy(foe.body,id)
		m.act(hero,"skill")
		m.advance(0.21)
		check(foe.hp == 320 - 1.5*Manager.Elements.DAMAGE[weakness],id+" weakness")

func test_arena():
	var arena = load("res://tests/combat/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 9:
		var event = InputEventKey.new()
		event.pressed = true
		event.keycode = KEY_B
		arena._input(event)
		arena.manager.advance(0.4)
		arena._physics_process(0.02)
		arena._process(0.02)
		check(arena.hero.target != null and arena.hud.text.contains(arena.boss.id),"arena encounter")
	arena.free()

# Play the full 380 HP duel through the public input API at 60 Hz.
func test_final():
	setup("Akio")
	m.detach(foe)
	var forms = []
	m.boss_phase_changed.connect(func(_actor,_phase,form): forms.append(form))
	foe = m.enemy(foe.body,"Shion",[],1.0,380.0)
	m.switch_target(hero)
	var previous = wins
	for frame in 60 * 90:
		if m.finished: break
		if foe.move != "" and foe.age < foe.startup and foe.startup - foe.age < 0.09:
			m.act(hero,"block")
		elif hero.guard:
			m.act(hero,"release")
		if foe.ward <= 0 and not hero.guard:
			if hero.counter > 0: m.act(hero,"counter")
			elif hero.charge >= 100: m.act(hero,"ultimate")
			elif hero.cooldown <= 0: m.act(hero,"skill")
			elif hero.stamina > 45: m.act(hero,"light")
		m.advance(1.0/60)
	check(forms == ["Eclipse Lord","Nightfall","Totality"],"Shion sequence")
	check(hero.hp > 0 and foe.hp == 0 and wins == previous + 1,"final duel")
