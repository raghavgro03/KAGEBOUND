extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var rig = preload("res://integration/shoulder.gd").new()
	var actor = CharacterBody3D.new()
	var camera = Camera3D.new()
	var wall = StaticBody3D.new()
	root.add_child(actor)
	root.add_child(camera)
	root.add_child(wall)
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(4,4,.2)
	wall.add_child(shape)
	wall.position = Vector3(0,1.5,1.7)
	for i in 3: await physics_frame
	rig.follow(camera,actor,0,.21,3,.016,false)
	assert(camera.position.z<1.5 and camera.position.z>1)
	wall.queue_free()
	for i in 3: await physics_frame
	rig.follow(camera,actor,0,.21,3,.016,false)
	assert(rig.length_m<2)
	for i in 90: rig.follow(camera,actor,0,.21,3,.016,false)
	assert(rig.length_m>2.95 and abs(camera.basis.x.y)<.001)
	rig.impact()
	assert(rig.kick>0)
	var event = InputEventKey.new()
	event.pressed = true
	event.keycode = KEY_F6
	rig.setting(event)
	rig.impact()
	assert(rig.kick==0)
	event.keycode = KEY_BRACKETRIGHT
	rig.setting(event)
	assert(rig.sensitivity>.0026)
	var target = Node3D.new()
	root.add_child(target)
	target.position = Vector3.RIGHT*3
	rig.tracking = true
	for i in 60: rig.follow(camera,actor,0,.21,3,.016,false,target)
	assert(camera.position.x < -2 and actor.rotation==Vector3.ZERO)
	print("CAMERA PASS")
	quit()
