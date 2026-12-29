extends RefCounted

var body: Node3D
var id: String
var hostile: bool
var hp: float
var maximum: float
var radius := 0.38
var height := 1.9
var stamina_regen := 24.0
var sword_scale := 1.0
var stamina := 100.0
var posture := 0.0
var charge := 0.0
var guard := false
var parry := 0.0
var counter := 0.0
var stun := 0.0
var roll := 0.0
var direction := Vector3.ZERO
var ward := 0.0
var cooldown := 0.0
var move := ""
var age := 0.0
var startup := 0.0
var duration := 0.0
var queued := ""
var chain := 0
var hits := []
var zones := []
var power := 0.0
var phase := 1
var brain
var target
var exposed := true

func _init(actor, identity, enemy, health):
	body = actor
	id = identity
	hostile = enemy
	maximum = health
	hp = health

func cancel():
	move = ""
	queued = ""
	zones.clear()
	guard = false
	parry = 0
	chain = 0

func tick(dt):
	for key in ["parry","counter","stun","roll","ward","cooldown"]:
		set(key, maxf(0, get(key) - dt))
	if move == "" and not guard and stun <= 0 and roll <= 0:
		stamina = minf(100, stamina + stamina_regen * dt)
		posture = maxf(0, posture - 18 * dt)

func forward():
	return -body.global_basis.z.normalized()

func face(point):
	point.y = body.global_position.y
	if point.distance_squared_to(body.global_position) > 0.001:
		body.look_at(point)

func translate_by(offset):
	if body is CharacterBody3D:
		body.move_and_collide(offset)
	else:
		body.global_position += offset
