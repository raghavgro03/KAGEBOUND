extends SceneTree

# Compare a paired LOD swap from an identical camera. Include the two
# symmetrical house fronts and canopies if they cross in the same .25 m step.
func _initialize():
	run.call_deferred()

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.content_scale_size = Vector2i.ZERO
	var w = load("res://world/explore.tscn").instantiate()
	root.add_child(w)
	w.set_physics_process(false)
	var tiles = w.loaded
	for cell in [12,18,26]:
		set_meta("cedar_cell",cell)
		w.stream(Vector3(118,0,118))
		await process_frame
		w.stream(Vector3.ZERO)
		var tile = tiles[8]
		while tile.is_baking() or not tile.scenery.pending.is_empty():
			await process_frame
		await RenderingServer.frame_post_draw
		var changes = {}
		for group in tile.scenery.get_children():
			var lod = group.get_meta("lod")
			if lod<0:
				continue
			var center = group.multimesh.get_aabb().get_center()
			var lateral = Vector2(center.x,center.y-1.75).length_squared()
			if lateral>=19*19:
				continue
			var threshold = center.z+sqrt(19*19-lateral)
			if threshold>31 or threshold< -12:
				continue
			var step = floori((31-threshold)*4)
			if not changes.has(step):
				changes[step]=[]
			changes[step].append(group)
		var peak := -1
		var chosen := 0
		for step in changes:
			var swap = 0
			for group in changes[step]:
				var mm = group.multimesh
				swap += (1 if group.get_meta("lod")==0 else -1)*mm.instance_count*mm.mesh.get_faces().size()/3
			if swap>peak:
				peak=swap
				chosen=step
		if peak<=0:
			push_error("No LOD pair")
			quit(1)
			return
		var z = 31-chosen*.25
		w.camera.position = Vector3(0,1.75,z)-w.player.position
		w.camera.look_at(Vector3(0,2.3,z-14))
		var frames = []
		for lod in [0,1]:
			for group in changes[chosen]:
				group.visibility_range_end = 0
				group.visibility_range_begin = 0
				group.visible = group.get_meta("lod")==lod
			for j in 2:
				await RenderingServer.frame_post_draw
			var img = root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			frames.append(img.get_data())
		var pixels := 0
		var a: PackedByteArray = frames[0]
		var b: PackedByteArray = frames[1]
		for k in range(0,a.size(),3):
			if maxi(absi(a[k]-b[k]),maxi(absi(a[k+1]-b[k+1]),absi(a[k+2]-b[k+2])))>=16:
				pixels+=1
		print("SWAP ",cell," z ",z," triangles ",peak," changed pixels ",pixels," of ",a.size()/3)
	print("Pop PASS")
	quit()
