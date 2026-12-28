extends RefCounted

const NAMES = {"Ren":"Storm","Aya":"Tide","Goro":"Ember","Sora":"Wind",
	"Yuki":"Frost","Daichi":"Stone","Hana":"Bloom","Akio":"Light"}
const DAMAGE = {"Storm":45,"Tide":36,"Ember":62,"Wind":30,
	"Frost":35,"Stone":38,"Bloom":26,"Light":39}

static func cast(actor, ultimate):
	var element = NAMES[actor.id]
	var heal = 14 if ultimate else 0
	match element:
		"Tide": heal += 32 if ultimate else 12
		"Wind": actor.stamina = 100 if ultimate else actor.stamina + 20
		"Stone": actor.ward = 6 if ultimate else 3
		"Bloom":
			heal += 50 if ultimate else 20
			actor.posture = 0
		"Light": actor.charge = minf(100, actor.charge + (40 if ultimate else 25))
	actor.hp = minf(actor.maximum, actor.hp + heal)

static func impact(actor, victim, ultimate):
	match NAMES[actor.id]:
		"Storm": victim.posture += 70 if ultimate else 30
		"Wind": victim.translate_by(actor.body.global_position.direction_to(victim.body.global_position) * (4 if ultimate else 1.8))
		"Frost":
			victim.cancel()
			victim.stun = 2.5 if ultimate else 1.5
