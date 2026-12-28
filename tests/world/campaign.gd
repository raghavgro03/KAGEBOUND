extends SceneTree

const Adapter = preload("res://world/campaign_art.gd")

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://world.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.ui.hide()
	var actors = [game.hero,game.resident,game.token]
	for foe in game.foes:
		actors.append(foe.p)
	var initial = actors.map(func(node): return node.global_transform)
	assert(game.land.get_child_count()==8)
	for stage in 8:
		var road = game.land.get_child(stage)
		assert(road.position.is_equal_approx(Vector3(0,0,-41.76*stage)))
		var saved = road.get_children()
		var before = road.transform
		if stage==0:
			await photo("before",game)
		var art = Adapter.dress(road,stage)
		assert(art and art == Adapter.dress(road,stage))
		assert(road.transform == before)
		var paving = 0
		for part in saved:
			if part.visible and part.material_override.albedo_color.to_html(false) in ["bba795","ad9c94","cdbba5"]:
				paving += part.multimesh.instance_count
		assert(paving == 120)
		assert(art.find_children("*","CollisionObject3D",true,false).is_empty())
		assert(initial == actors.map(func(node): return node.global_transform))
		if stage==0:
			await photo("after",game)
		art.free()
		assert(saved.all(func(node): return node.visible))
	print("Campaign art PASS")
	quit()

func photo(tag,game):
	if "--views" not in OS.get_cmdline_user_args():
		return
	game.cam.position = Vector3(0,2.7,10)
	game.cam.look_at(Vector3(0,1.5,-7))
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_jpg("user://campaign-"+tag+".jpg",.93)==OK)
