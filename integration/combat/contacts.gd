extends "res://combat/combat_manager.gd"

# Observe the existing resolver. Its synchronous cues distinguish guard outcomes
# from misses and immunity without running any additional damage calculation.
signal contact_confirmed(event: Dictionary)
var pending := {}

func resolve(a,b):
	var direction = a.body.global_position.direction_to(b.body.global_position)
	if direction.is_zero_approx(): direction = a.forward()
	pending = {
		"attacker":a, "target":b, "action":a.move, "age":a.age,
		"startup":a.startup, "duration":a.duration, "blade_direction":a.forward(),
		"direction":direction, "position":b.body.global_position + Vector3.UP * b.height * 0.58 - direction * b.radius,
		"intensity":clampf(a.power / 40.0,0.35,1.0), "amount":0.0, "initial_hp":b.hp
	}
	super.resolve(a,b)
	pending = {}

func cue(actor,event):
	if not pending.is_empty() and pending.target==actor:
		if event=="guard_break":
			pending.outcome = event
		elif event in ["parry","block","hit"]:
			if not pending.has("outcome"): pending.outcome = event
			if event=="hit":
				pending.amount = pending.initial_hp-actor.hp
				pending.intensity = clampf(pending.amount/40.0,.35,1)
			elif event=="parry":
				pending.position = actor.body.to_global(Vector3(.52,1.47,-1.04))
				pending.intensity = .85
			contact_confirmed.emit(pending)
	super.cue(actor,event)
