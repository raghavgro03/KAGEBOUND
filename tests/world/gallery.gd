extends SceneTree

const SHOTS = [
	[0,Vector3(0,1.7,-4),Vector3(0,3,-11)],
	[8,Vector3(0,1.7,8),Vector3(0,2,-10)],
	[8,Vector3(-2,1.65,2),Vector3(-11,2.3,7)],
	[0,Vector3(0,1.7,-12),Vector3(13,3,-21)]
]

func _initialize():
	run.call_deferred()

func run():
	root.content_scale_size = Vector2i.ZERO
	var world = load("res://world/explore.tscn").instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	for shot in SHOTS:
		var p = world.center(shot[0])
		world.stream(p)
		world.camera.global_position=p+shot[1]
		world.camera.look_at(p+shot[2])
		for i in 3:
			await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_jpg("user://v%d.jpg"%shot[1].z,.94)!=OK:
			quit(1)
			return
	print("Gallery PASS")
	quit()
