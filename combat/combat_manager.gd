extends Node

const Tactics = preload("res://ai/tactics.gd")
const Fighter = preload("res://combat/fighter.gd")
const Elements = preload("res://abilities/elements.gd")

signal contact_confirmed(event: Dictionary)
signal animation_requested(actor, action)
signal damage(source, victim, amount)
signal visual_effect(actor, effect)
signal sound_effect(actor, effect)
signal boss_phase_changed(actor, phase, form)
signal died(actor)
signal victory(hero)
signal telegraph(actor, zones, seconds)
signal target_changed(actor, target)

var fighters := []
var obstacle_mask := 0
var finished := false

func attach(body: Node3D, id: String, hostile := false, health := 100.0):
	if not hostile and not Elements.NAMES.has(id):
		return null
	var actor = Fighter.new(body, id, hostile, health)
	fighters.append(actor)
	return actor

func enemy(body: Node3D, id: String, route := [], difficulty := 1.0, health := 0.0):
	var boss = Tactics.BOOK.has(id)
	var a = attach(body,id,true,health if health > 0 else (320 if boss else 60))
	a.brain = Tactics.new(a,route,difficulty)
	if boss: boss_phase_changed.emit(a,1,Tactics.BOOK[id][1][0])
	return a

func detach(actor):
	fighters.erase(actor)
	for other in fighters:
		if other.target == actor:
			other.target = null
			target_changed.emit(other, null)
	actor.target = null

func visible_to(a, b):
	if obstacle_mask == 0:
		return true
	var ray = PhysicsRayQueryParameters3D.create(a.body.global_position + Vector3.UP,
		b.body.global_position + Vector3.UP, obstacle_mask)
	return a.body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func switch_target(a, step := 1):
	var options = fighters.filter(func(b): return b.hostile != a.hostile and b.hp > 0 and b.exposed and is_instance_valid(b.body) and a.body.global_position.distance_to(b.body.global_position) <= 18 and visible_to(a,b))
	options.sort_custom(func(x,y): return a.body.global_position.distance_squared_to(x.body.global_position) < a.body.global_position.distance_squared_to(y.body.global_position))
	var i = options.find(a.target)
	a.target = null if options.is_empty() or step == 0 else options[0 if i < 0 else posmod(i + step, options.size())]
	target_changed.emit(a, a.target)
	return a.target

func cue(a, event):
	visual_effect.emit(a, event)
	sound_effect.emit(a, event)

func act(a, action: String, direction := Vector3.ZERO):
	if action == "release":
		a.guard = false
		a.parry = 0
		return true
	if a.hp <= 0 or a.stun > 0 or a.roll > 0 or finished or a.hostile:
		return false
	if a.move != "":
		if action in ["light","heavy"] and a.move in ["light","heavy"] and a.age >= a.startup and a.chain < 3:
			a.queued = action
			return true
		return false
	if action == "block":
		if not a.guard and a.stamina >= 8:
			a.guard = true
			a.parry = 0.16
			a.stamina -= 8
			animation_requested.emit(a, action)
		return a.guard
	var costs = {"light":12,"heavy":24,"counter":0,"dodge":20,"skill":40,"ultimate":0}
	if not costs.has(action) or a.stamina < costs[action]:
		return false
	if (action == "counter" and a.counter <= 0) or (action == "ultimate" and a.charge < 100) or (action == "skill" and a.cooldown > 0):
		return false
	a.stamina -= costs[action]
	a.guard = false
	a.parry = 0
	if action == "dodge":
		a.direction = direction.slide(Vector3.UP).normalized()
		if a.direction == Vector3.ZERO:
			a.direction = -a.forward()
		a.roll = 0.36
		animation_requested.emit(a, action)
		return true
	if action == "counter": a.counter = 0
	if action == "ultimate": a.charge = 0
	if action == "skill": a.cooldown = 3
	a.chain += 1
	a.move = action
	a.age = 0
	a.hits.clear()
	a.startup = {"light":0.12,"heavy":0.36,"counter":0.06,"skill":0.2,"ultimate":0.45}[action]
	a.duration = a.startup + (0.46 if action in ["heavy","ultimate"] else 0.26)
	a.power = {"light":16,"heavy":35,"counter":50,"skill":0,"ultimate":0}[action] + 5 * (a.chain - 1)
	animation_requested.emit(a, action)
	return true

func _physics_process(dt):
	advance(dt)

func advance(dt):
	if dt <= 0: return
	for a in fighters.duplicate():
		if not is_instance_valid(a.body):
			detach(a)
	if finished:
		return
	for a in fighters:
		if finished: break
		if a.hp <= 0 or not a.exposed: continue
		if a.target != null:
			if a.target.hp <= 0 or not a.target.exposed or a.body.global_position.distance_to(a.target.body.global_position) > 18 or not visible_to(a,a.target):
				switch_target(a, 0)
			elif a.move == "":
				a.face(a.target.body.global_position)
		if a.roll > 0:
			a.translate_by(a.direction * minf(dt,a.roll) * 8)
		a.tick(dt)
		if a.brain != null and a.stun <= 0 and a.move == "":
			a.brain.think(self,a,dt)
		if a.move == "": continue
		var old = a.age
		if a.move in ["collapse","singularity"] and old < a.startup:
			for victim in fighters:
				if not victim.hostile and victim.hp > 0 and victim.roll <= 0 and visible_to(a,victim):
					var pull = a.zones[0].center - victim.body.global_position
					victim.translate_by(pull.slide(Vector3.UP).limit_length(2 * minf(dt,a.startup-old)))
		a.age += dt
		if old < a.startup and a.age >= a.startup:
			if a.move in ["skill","ultimate"]:
				Elements.cast(a,a.move == "ultimate")
			cue(a, Elements.NAMES[a.id] if a.move in ["skill","ultimate"] else a.move)
		if a.age >= a.startup and old < a.startup + 0.1:
			for b in fighters.duplicate():
				if a.move == "" or finished: break
				if b.hostile == a.hostile or b.hp <= 0 or not b.exposed or b.get_instance_id() in a.hits: continue
				if overlaps(a,b) and visible_to(a,b):
					a.hits.append(b.get_instance_id())
					resolve(a,b)
		if a.age >= a.duration and a.move != "":
			var next = a.queued
			a.move = ""
			a.queued = ""
			a.zones.clear()
			if next == "" or not act(a,next): a.chain = 0

# Vertical hurt cylinder against a horizontal blade segment or annulus.
func overlaps(a,b):
	var origin = a.body.global_position
	var p = b.body.global_position
	if p.y > origin.y + 1.5 or p.y + b.height < origin.y + 0.5: return false
	p.y = origin.y
	if a.hostile:
		for zone in a.zones:
			var d = p.distance_to(zone.center)
			if d <= zone.outer + b.radius and d + b.radius >= zone.inner: return true
		return false
	if a.move in ["skill","ultimate"]:
		return p.distance_to(origin) <= (9 if a.move == "ultimate" else 5) + b.radius
	var tip = origin + a.forward() * (2.6 if a.move == "heavy" else 2.1)
	return Geometry3D.get_closest_point_to_segment(p,origin,tip).distance_to(p) <= b.radius + 0.32

func stagger(a, seconds):
	a.cancel()
	a.stun = seconds
	animation_requested.emit(a,"stagger")

func resolve(a,b):
	if b.roll > 0.1 or b.ward > 0: return
	var direction = a.body.global_position.direction_to(b.body.global_position)
	if direction.is_zero_approx(): direction = a.forward()
	var event = {
		"attacker":a, "target":b, "action":a.move, "age":a.age,
		"startup":a.startup, "duration":a.duration, "blade_direction":a.forward(),
		"direction":direction, "position":b.body.global_position + Vector3.UP * b.height * 0.58 - direction * b.radius,
		"intensity":clampf(a.power / 40.0,0.35,1.0), "amount":0.0
	}
	var amount = a.power
	var elemental = a.move in ["skill","ultimate"]
	if elemental:
		var element = Elements.NAMES[a.id]
		amount = Elements.DAMAGE[element] * (2 if a.move == "ultimate" else 1)
		if b.brain != null and b.brain.boss and Tactics.BOOK[b.id][0] == element:
			amount *= 1.5
			cue(b,"weakness")
		Elements.impact(a,b,a.move == "ultimate")
	if b.guard and b.forward().dot(b.body.global_position.direction_to(a.body.global_position)) > 0:
		if b.parry > 0:
			b.counter = 0.8
			stagger(a,0.75)
			event.position = b.body.to_global(Vector3(0.52,1.47,-1.04))
			event.outcome = "parry"
			event.intensity = 0.85
			contact_confirmed.emit(event)
			cue(b,"parry")
			return
		b.stamina = maxf(0,b.stamina - amount)
		b.posture += amount * 2
		if b.stamina > 0 and b.posture < 100:
			event.outcome = "block"
			contact_confirmed.emit(event)
			cue(b,"block")
			return
		b.posture = 100
		event.outcome = "guard_break"
		cue(b,"guard_break")
	b.posture += amount * 0.65
	if b.posture >= 100:
		b.posture = 0
		stagger(b,1.1)
	if not a.hostile and not elemental: a.charge = minf(100,a.charge + 15)
	var before = b.hp
	b.hp = maxf(0,b.hp - amount)
	if b.brain != null:
		b.brain.memory = 2
		b.brain.last_seen = a.body.global_position
		b.brain.transform(self,b)
	event.amount = before - b.hp
	event.intensity = clampf(event.amount / 40.0,0.35,1.0)
	if not event.has("outcome"): event.outcome = "hit"
	contact_confirmed.emit(event)
	damage.emit(a,b,before - b.hp)
	cue(b,"hit")
	if b.hp == 0:
		b.cancel()
		animation_requested.emit(b,"death")
		died.emit(b)
		if not b.hostile:
			finished = true
		elif fighters.all(func(f): return not f.hostile or f.hp <= 0):
			finished = true
			victory.emit(a)
