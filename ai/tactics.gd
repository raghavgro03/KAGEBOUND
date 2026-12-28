extends RefCounted

# Weakness followed by [form, attack rotation] entries.
const BOOK = {
	"Kuroha":["Storm",["Raven","talons feathers"],["Black Wings","wings talons feathers"]],
	"Suzu":["Stone",["Bell Maiden","chime echo"],["Great Bell","resonance echo chime"]],
	"Ibara":["Ember",["Thorn","roots briar"],["Flowering Tree","grove roots briar"]],
	"Kagami":["Wind",["Mirror","shard reflection"],["Crystal Halo","prism reflection shard"]],
	"Nuime":["Frost",["Puppeteer","thread stitch"],["Spider Loom","web stitch thread"]],
	"Sakuya":["Bloom",["Dream","mist sleep"],["Moon Moth","eyes mist sleep"]],
	"Rengan":["Tide",["Monolith","boulder quake"],["Gravity Well","collapse quake boulder"]],
	"Shion":["Light",["Eclipse Lord","orb crescent"],["Nightfall","moons crescent orbit"],["Totality","singularity moons corona crescent"]]
}

var route: Array
var waypoint := 0
var memory := 0.0
var last_seen := Vector3.ZERO
var state := "patrol"
var delay := 0.35
var index := 0
var difficulty: float
var boss: bool

func _init(actor, points, level):
	route = points.duplicate()
	difficulty = clampf(level,0.5,2)
	boss = BOOK.has(actor.id)

func transform(manager, actor):
	if not boss: return
	var forms = BOOK[actor.id]
	if actor.phase >= forms.size() - 1: return
	var threshold = actor.maximum * (1.0 - float(actor.phase) / (forms.size() - 1))
	if actor.hp > threshold: return
	# A single overkill cannot skip a playable form.
	actor.hp = threshold
	actor.phase += 1
	actor.cancel()
	actor.stun = 0.65
	actor.ward = 0.7
	actor.posture = 0
	delay = 0.12
	index = 0
	manager.boss_phase_changed.emit(actor,actor.phase,forms[actor.phase][0])
	manager.animation_requested.emit(actor,"transform")
	manager.cue(actor,forms[actor.phase][0])

func walk(actor, point, speed, dt):
	var delta = (point - actor.body.global_position).slide(Vector3.UP)
	actor.face(point)
	actor.translate_by(delta.limit_length(speed * dt))

func think(manager, actor, dt):
	delay -= dt
	var origin = actor.body.global_position
	var nearest = null
	var distance = 16.0 if boss else 11.0
	for candidate in manager.fighters:
		if candidate.hostile or candidate.hp <= 0: continue
		var p = candidate.body.global_position
		var d = origin.distance_to(p)
		if d > distance or not manager.visible_to(actor,candidate): continue
		if not boss and d > 2.5 and memory <= 0 and actor.forward().dot(origin.direction_to(p)) < 0.4: continue
		nearest = candidate
		distance = d
	if nearest == null:
		memory -= dt
		if memory > 0:
			state = "search"
			walk(actor,last_seen,3,dt)
		else:
			state = "patrol"
			if not route.is_empty():
				if origin.distance_to(route[waypoint]) < 0.3:
					waypoint = (waypoint + 1) % route.size()
				walk(actor,route[waypoint],1.4,dt)
		return
	memory = 2
	last_seen = nearest.body.global_position
	actor.face(last_seen)
	var speed = (2.6 + actor.phase * 0.5) * sqrt(difficulty)
	if distance > (7 if boss else 2.1):
		state = "pursuit"
		walk(actor,last_seen,speed,dt)
	elif delay > 0:
		state = "flank"
		actor.translate_by(actor.body.global_basis.x.normalized() * dt * (1 if index % 2 else -1))
	else:
		state = "attack"
		var pattern = "cut thrust" if not boss else BOOK[actor.id][actor.phase][1]
		var attacks = pattern.split(" ")
		var attack = attacks[index % attacks.size()]
		index += 1
		if nearest.guard and not boss: attack = "crush"
		actor.move = attack
		actor.age = 0
		actor.hits.clear()
		actor.startup = maxf(0.32,(1.05 if boss or attack == "crush" else 0.72) / sqrt(difficulty) - 0.14 * (actor.phase - 1))
		actor.duration = actor.startup + 0.42
		actor.power = (32 if attack == "crush" else (16 if boss else 12)) * difficulty * (1 + 0.2 * (actor.phase - 1))
		actor.zones = pattern_zones(attack,origin,last_seen)
		delay = 0.85 / (difficulty * actor.phase)
		manager.telegraph.emit(actor,actor.zones.duplicate(true),actor.startup)
		manager.animation_requested.emit(actor,attack)

static func circle(center, outer, inner = 0.0):
	return {"center":center,"outer":outer,"inner":inner}

static func pattern_zones(attack, origin, point):
	point.y = origin.y
	var forward = origin.direction_to(point)
	var side = forward.cross(Vector3.UP)
	var result = []
	match attack:
		"cut": return [circle(origin + forward,1.25)]
		"crush": return [circle(origin + forward,1.65)]
		"thrust","thread","shard","talons":
			for i in (4 if attack == "thrust" else 10):
				result.append(circle(origin + forward * (i+1) * 0.8,0.85 if attack == "talons" else 0.55))
		"wings","reflection","eyes","moons","feathers":
			var spacing = {"wings":1.4,"reflection":2.6,"eyes":2.1,"moons":1.8,"feathers":1.0}[attack]
			for i in range(-2,3): result.append(circle(point + side * i * spacing,spacing * 0.65))
		"echo","resonance","quake","orbit","corona":
			var radius = {"echo":4,"resonance":7,"quake":6,"orbit":5,"corona":8}[attack]
			result.append(circle(origin,radius,radius - 2.4))
			if attack in ["resonance","corona"]: result.append(circle(origin,2.1))
		"web","prism","grove","mist","stitch","roots":
			var n = {"web":8,"prism":6,"grove":5,"mist":4,"stitch":2,"roots":3}[attack]
			result.append(circle(point,1.15))
			for i in n: result.append(circle(point + Vector3.RIGHT.rotated(Vector3.UP,TAU*i/n)*2.5,1))
		"briar","crescent":
			for i in range(-4,5):
				result.append(circle(point + side*i*0.8 - forward*i*i*0.14,0.8))
		"collapse","singularity":
			result.append(circle(point,2.3))
			if attack == "singularity": result.append(circle(point,6,4.5))
		_:
			result.append(circle(point,{"chime":1.6,"sleep":2.4,"boulder":2,"orb":1.8}[attack]))
	return result
