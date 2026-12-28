extends SceneTree

const Combat = preload("res://combat/combat_manager.gd")
const DT = 1.0 / 60
var events := []
var confirmed := 0
var cameras := 0
var errors := 0
var feedback
var hits := []
var count := 0

func _initialize():
	run.call_deferred()

func body(m, z):
	var node = Node3D.new()
	m.add_child(node)
	node.position.z = z
	node.add_child(Node3D.new())
	return node

func expect(ok, label):
	if not ok:
		errors += 1
		printerr("FAIL ",label)

func snapshot(a):
	return [a.id,a.body.position,a.body.rotation,a.hp,a.stamina,a.posture,a.charge,a.cooldown,
		a.move,a.age,a.chain,a.queued,a.guard,a.roll,a.stun,a.ward,a.counter,a.parry,a.phase,
		a.brain.state if a.brain else "",a.brain.delay if a.brain else 0]

func observe(m, mode):
	pass

func replay(label, mode):
	events.clear()
	confirmed = 0
	cameras = 0
	hits.clear()
	var m = Combat.new()
	root.add_child(m)
	m.set_physics_process(false)
	m.damage.connect(func(a,b,n):
		events.append(["damage",a.id,b.id,n])
		confirmed += 1)
	m.visual_effect.connect(func(a,s):
		events.append(["fx",a.id,s])
		if s in ["parry","block"]: confirmed += 1)
	m.sound_effect.connect(func(a,s): events.append(["sound",a.id,s]))
	m.animation_requested.connect(func(a,s): events.append(["anim",a.id,s]))
	m.boss_phase_changed.connect(func(a,p,s): events.append([a.id,p,s]))
	m.telegraph.connect(func(a,z,t): events.append(["warn",a.id,z,t]))
	m.died.connect(func(a): events.append(["death",a.id]))
	m.victory.connect(func(a): events.append(["win",a.id]))
	var elemental = label in Combat.Elements.NAMES
	var hero = m.attach(body(m,0),label if elemental else "Ren")
	var foe
	if label in ["parry","miss","dodge","death","interrupt","pause"]:
		foe = m.enemy(body(m,-1.5),"Scout")
		foe.brain.delay = 0
	else:
		foe = m.attach(body(m,-1.5),"Dummy",true,500)
	if label == "death": hero.hp = 1
	if label == "pair": m.attach(body(m,-1.8),"Other",true)
	if label == "phases":
		foe.id = "Shion"
		foe.brain = Combat.Tactics.new(foe,[],1)
		foe.brain.delay = 99
		foe.maximum = 60
		foe.hp = 60
	observe(m,mode)
	for frame in 210:
		match label:
			"combo","pair":
				if frame in [0,12,36]: m.act(hero,"light")
			"parry":
				if frame == 39: m.act(hero,"block")
			"miss":
				if frame == 45: m.act(hero,"block")
			"dodge":
				if frame == 38: m.act(hero,"dodge")
			"interrupt":
				if frame == 0: m.act(hero,"heavy")
				if frame == 6: m.stagger(hero,0.4)
			"pause":
				if frame == 42: paused = true
				if frame == 52: paused = false
			"phases":
				if frame in [0,65,130]:
					hero.charge = 100
					m.act(hero,"ultimate")
			_:
				if elemental and frame == 0: m.act(hero,"skill")
				if elemental and frame == 70:
					hero.charge = 100
					m.act(hero,"ultimate")
		if m.can_process():
			m.advance(DT)
		events.append([frame,m.finished,m.fighters.map(snapshot)])
	var digest = var_to_bytes(events).hex_encode().sha256_text()
	count += confirmed
	m.free()
	return digest

func run():
	var labels = ["combo","pair","parry","miss","dodge","interrupt","death","phases","pause"] + Combat.Elements.NAMES.keys()
	for label in labels:
		var baseline = replay(label,0)
		print(label," ",baseline," ",confirmed)
		expect(replay(label,0) == baseline,label)
	quit(int(errors > 0))
