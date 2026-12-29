extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var actor=preload("res://integration/cast/actor.gd").new()
	actor.rotation.y=PI
	root.add_child(actor)
	for index in 8:
		for low in [true,false]:
			assert(actor.equip(actor.ROSTER[index],low))
			actor.set_exploring(true)
			for pair in [[0.,"RoamIdle"],[1.6,"RoamWalk"],[5.,"RoamJog"],[10.,"RoamSprint"]]:
				actor.locomotion(pair[0],1./60)
				actor.player.advance(.23)
				assert(actor.player.current_animation==pair[1])
				var minimum=INF
				var maximum=-INF
				for i in 16:
					actor.player.seek(i*actor.player.current_animation_length/16.,true)
					var grip=actor.socket_world("Weapon")
					var hip=actor.socket_world("Scabbard")
					assert((grip.origin-grip.basis.z*.101).distance_to(hip.origin)<.003)
					assert(actor.socket_world("Root").origin.length()<.001)
					var wrist=actor.socket_world("Hand.R").origin
					minimum=minf(minimum,wrist.z)
					maximum=maxf(maximum,wrist.z)
				assert(maximum-minimum>(.025 if pair[0]==0 else .22))
			for i in 8:
				actor.dash(Vector3(sin(i*PI/4),0,-cos(i*PI/4)),.3)
				assert(actor.player.current_animation=="RoamDash%d"%i)
				actor.player.advance(.31)
				actor.locomotion(0.,1./60)
				assert(actor.player.current_animation=="RoamIdle")
			actor.set_exploring(false)
			assert(actor.play("Draw"))
			assert(actor.player.current_animation=="Draw")
			actor.dash(Vector3.FORWARD,.36)
			assert(actor.player.current_animation=="Dash0")
			await process_frame
	print("FREE GAITS PASS")
	quit()
