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
