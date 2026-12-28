extends SceneTree

func _initialize():
	call_deferred("run")

func button(scene,index):
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = true
	scene._input(event)

func sticks(scene):
	var ev := InputEventJoypadMotion.new()
	ev.axis = JOY_AXIS_LEFT_Y
	ev.axis_value = -.1
	scene._input(ev)
	assert(scene.pad.direction()==Vector2.ZERO)
	ev.axis_value = -1
	scene._input(ev)
	var v = scene.direction() if scene.has_method("direction") else scene.move_dir()
	assert(v.is_equal_approx(Vector3.FORWARD.rotated(Vector3.UP,scene.yaw)))
	ev.axis_value = 0
	scene._input(ev)
	ev.axis = JOY_AXIS_RIGHT_X
	ev.axis_value = .8
	ev.device = -1
	scene._input(ev)
	assert(scene.pad.orbit(.1).x>0)
	ev.axis_value = 0
	scene._input(ev)

func run():
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://integration/cast/forest_manifest.json"))
	assert(manifest.assets.size()==38)
	for asset in manifest.assets:
		assert(FileAccess.get_sha256("res://"+asset.destination)==asset.sha256)
	var main = load("res://world.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	button(main,JOY_BUTTON_A)
	assert(main.state=="play" and main.cam.environment==main.visuals.gfx.env)
	sticks(main)
	button(main,JOY_BUTTON_START)
	assert(main.state=="paused")
	button(main,JOY_BUTTON_START)
	assert(main.state=="play")
	main.yaw = .6
	button(main,JOY_BUTTON_RIGHT_STICK)
	assert(main.yaw==0)
	assert(reload_current_scene()==OK)
	await scene_changed
	button(current_scene,JOY_BUTTON_Y)
	await scene_changed
	var j = current_scene
	j.set_physics_process(false)
	sticks(j)
	assert(j.camera.environment==j.gfx.env)
	assert(j.champion.socket_world("Scabbard").origin.distance_to(j.player.position)<2)
	assert(j.champion.model.scene_file_path.begins_with("res://integration/cast/"))
	assert(j.gfx.surfaces.water.shader.resource_path=="res://integration/light/water.gdshader")
	var home = j.loaded[8]
	var map = j.get_world_3d().navigation_map
	j.journey.data.taken.append("herb8")
	var passes := 0
	for a in j.GRID:
		for b in j.GRID:
			var p = j.center(a)
			var q = j.center(b)
			if p.distance_to(q)!=80: continue
			j.stream(p)
			await process_frame
			await physics_frame
			j.stream(p.lerp(q,.5))
			assert(j.loaded.has(a) and j.loaded.has(b))
			assert(j.links.has(Vector2i(mini(a,b),maxi(a,b))))
			for id in [a,b]:
				while j.loaded[id].is_baking(): await physics_frame
			var path = PackedVector3Array()
			for retry in 180:
				await physics_frame
				OS.delay_msec(3)
				path = NavigationServer3D.map_get_path(map,p,q,true)
				if path.size()>1 and path[0].distance_to(p)<1 and path[-1].distance_to(q)<1:
					break
			assert(path.size()>1 and path[0].distance_to(p)<1 and path[-1].distance_to(q)<1,"%d to %d"%[a,b])
			j.stream(q.lerp(p,-.05))
			for i in 3: await physics_frame
			var tile = j.parked[a]
			assert(not tile.visible and not tile.enabled and not tile.can_process())
			for point in tile.points:
				assert(not point.is_in_group("kage_"+point.get_meta("kind")))
			for pos in [p,q]:
				var at = pos+Vector3(1.5,0,6)
				var hit = j.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*3,at-Vector3.UP*2))
				assert(hit.is_empty()==(pos==p))
			passes += 1
	j.stream(Vector3.ZERO)
	assert(j.loaded[8]==home and passes==24)
	for point in home.points:
		if point.get_meta("kind")=="herb": assert(not point.visible)
	print("PAD AND TRAVEL PASS ",passes)
	quit()
