extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var stage = load("res://characters/forest/duel.tscn").instantiate()
	root.add_child(stage)
	stage.set_process(false)
	stage.toggle_turn()
	stage.angle = .6
	stage.frame_camera()
	for i in stage.models.size():
		stage.change_actor(i,false)
		assert(stage.chosen == i)
		stage.caption.text = stage.models[i]
		stage.lead.player.advance(.3)
		stage.lead.player.pause()
		await process_frame
		await RenderingServer.frame_post_draw
		var still := root.get_texture().get_image()
		var crop := still.get_region(Rect2(368,0,544,720))
		assert(crop.save_png("user://forest-"+stage.models[i]+".png")==OK)
	quit()
