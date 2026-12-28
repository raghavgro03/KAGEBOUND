extends SceneTree

# Use a graphical Godot build. Output goes to the project user data directory.
func _initialize():
	capture.call_deferred()

func capture():
	var showcase = load("res://characters/showcase.tscn").instantiate()
	root.add_child(showcase)
	var samples := ["Walk","Heavy","Sheathe","RenUltimate","Death","Combo"]
	for index in showcase.actor.ROSTER.size()+samples.size():
		var extra: int = index - showcase.actor.ROSTER.size()
		var i: int = index if extra < 0 else 0
		showcase.roster.select(i)
		showcase.refresh(i)
		var label: String = showcase.actor.ROSTER[i]
		var clip := "Transform" if i >= 8 else "Idle"
		if extra >= 0:
			clip = samples[extra]
			label += "-" + clip
		showcase.distance = 7.0 if i >= 8 else (6.4 if extra >= 0 else 3.9)
		showcase.orbit()
		for j in showcase.clips.item_count:
			if showcase.clips.get_item_text(j) == clip:
				showcase.clips.select(j)
		showcase.actor.play(clip)
		var player: AnimationPlayer = showcase.actor.player
		player.advance(0)
		var phase := 1.0 if i >= 8 else 0.1
		if extra >= 0:
			phase = [0.25,0.45,1.0,0.42,1.0,0.5][extra]
		player.seek(player.current_animation_length * phase, true)
		player.pause()
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		assert(image.save_png("user://"+label+"-Godot.png") == OK)
	print(ProjectSettings.globalize_path("user://"))
	quit()
