extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var actor=preload("res://animations/animation_manager.gd").new()
	root.add_child(actor)
	for low in [false,true]:
		assert(actor.equip_forest("Ren",low))
		assert(actor.perform("Walk",0,.0))
		actor.player.advance(.19)
		var phase=actor.player.current_animation_position
		for i in 60: actor.update_walk_speed(8,1.0/60)
		assert(is_equal_approx(actor.player.current_animation_position,phase))
		assert(actor.player.get_playing_speed()>1.64)
		actor.player.speed_scale=0
		actor.update_walk_speed(1,.1)
		assert(actor.player.get_playing_speed()==0)
		actor.player.speed_scale=1
		assert(actor.perform("Cut2"))
		actor.update_walk_speed(8,.1)
		assert(actor.player.current_animation=="Cut2" and actor.player.get_playing_speed()==1)
	print("CADENCE PASS")
	quit()
