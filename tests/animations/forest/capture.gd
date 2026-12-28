extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var stage = load("res://characters/forest/duel.tscn").instantiate()
	root.add_child(stage)
	stage.set_process(false)
	for i in [0,1,2,3,4,5,6,7,8]:
		if i < 7:
			stage.start(i)
		elif i == 7:
			stage.toggle_turn()
		else:
			stage.angle = 2.7
			stage.frame_camera()
		for actor in [stage.lead,stage.opponent]:
			actor.player.advance(.14)
			actor.player.seek(actor.player.current_animation_length*.48,true)
			actor.player.pause()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://pose%d.png" % i)
	quit()
