extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var stage = preload("res://characters/showcase.tscn").instantiate()
	root.add_child(stage)
	for i in stage.actor.ROSTER.size():
		stage.roster.select(i)
		stage.refresh(i)
		var id = stage.actor.ROSTER[i]
		stage.distance = 4.1
		if stage.actor.player.has_animation("Transform"):
			stage.distance = 6.4
			stage.actor.play("Transform")
			stage.clips.select(stage.actor.player.get_animation_list().find("Transform"))
			stage.actor.player.seek(stage.actor.player.current_animation_length, true)
		stage.orbit()
		await process_frame
		await RenderingServer.frame_post_draw
		var path = "res://characters/previews/%s-Godot.png" % id
		assert(root.get_texture().get_image().save_png(path) == OK)
	quit()
