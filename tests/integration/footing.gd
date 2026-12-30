extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var floor_body=StaticBody3D.new()
	var floor_shape=CollisionShape3D.new()
	floor_shape.shape=BoxShape3D.new()
	floor_shape.shape.size=Vector3(12.,.2,12.)
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)
	floor_body.rotation.z=.24
	floor_body.position.y=-.1
	var pawn=CharacterBody3D.new()
	root.add_child(pawn)
	var actor=preload("res://integration/cast/actor.gd").new()
	pawn.add_child(actor)
	actor.equip("Ren",true)
	actor.set_exploring(true)
	var d=actor.dynamics
	for i in 35: await physics_frame
	assert(d.locked[0] and d.locked[1])
	assert(absf(d.ground[0]-d.ground[1])>.04)
	assert(d.pelvis<-.015)
	assert(d.slopes[0].dot(floor_body.basis.y)>.999)
	actor.locomotion(2.4,.016)
	for i in 12:
		actor.locomotion(2.55 if i%2 else 2.45,.016)
		assert(actor.player.current_animation=="RoamWalk")
	for i in 8:
		pawn.position.x+=.067
		await physics_frame
	assert(absf(d.glance)>.2)
	await physics_frame
	assert(d.settling>.1)
	pawn.position.x+=2.
	await physics_frame
	assert(d.settling<.001 and absf(d.glance)<.001)
	# Remote travelers have an animated skeleton without a local physics body.
	var remote=preload("res://integration/cast/actor.gd").new()
	root.add_child(remote)
	remote.equip("Aya",true)
	remote.set_exploring(true)
	var samples=[]
	remote.dynamics.modification_processed.connect(func():
		samples.append(remote.socket_world("Foot.R").origin.y)
	)
	for i in 3: await process_frame
	assert(not samples.is_empty())
	var base=samples[-1]
	remote.dynamics.tuck=1.
	for i in 3: await process_frame
	assert(samples[-1]>base+.16)
	print("FOOTING PASS")
	quit()
