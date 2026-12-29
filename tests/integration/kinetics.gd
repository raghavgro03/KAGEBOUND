extends SceneTree
var j
var capture := "--capture" in OS.get_cmdline_user_args()

func _initialize():
	call_deferred("run")

func shot(tag):
	if not capture: return
	for i in 3: await RenderingServer.frame_post_draw
	var err=root.get_texture().get_image().save_jpg("user://"+tag+".jpg",.97)
	assert(err==OK)
	print("CAPTURE ",tag)

func input(code):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	j._input(ev)

func run():
	var intro=load("res://realm.tscn").instantiate()
	root.add_child(intro)
	current_scene=intro
	await shot("00-title")
	intro.choose(1)
	await scene_changed
	j=current_scene
	for i in 6: await physics_frame
	assert(j.champion.exploring and j.current(j.player.position)==8)
	for i in 30: await physics_frame
	var d=j.champion.dynamics
	var start=j.player.position.y
	print("ground ",start," ",d.locked)
	assert(d.locked.has(true))
	# Slow lateral motion must leave the loaded ankle at its world anchor.
	var anchor=d.anchors[0]
	var measured=[]
	d.modification_processed.connect(func():
		if d.locked[0]: measured.append(j.champion.socket_world("Foot.R").origin)
	)
	for i in 6:
		j.player.position.x+=.006
		await physics_frame
	assert(not measured.is_empty())
	for sample in measured:
		assert((sample-anchor).slide(Vector3.UP).length()<.01)
	input(KEY_X)
	var high=start
	var landed=false
	for i in 65:
		await physics_frame
		high=maxf(high,j.player.position.y)
		if i==20: await shot("jump")
		if d.recovery>0.: landed=true
	print("height ",high-start," landed ",landed)
	assert(high-start>.7 and high-start<1.5 and landed and not d.airborne)
	j.champion.detail(true)
	assert(j.champion.dynamics==d)
	d.impact(5.)
	for i in 5: await physics_frame
	assert(absf(d.angles[1])>.03 and absf(d.angles[2])>.0001)
	for i in 65: await physics_frame
	assert(absf(d.angles[1])<.003)
	# Stop the dash before an obstacle without shortening the recovery.
	var wall=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(6,3,.2)
	wall.add_child(shape)
	j.add_child(wall)
	var forward=-j.champion.model.global_basis.z.normalized()
	wall.position=j.player.position+forward*2.+Vector3.UP
	wall.rotation.y=atan2(forward.x,forward.z)
	for i in 3: await physics_frame
	var origin=j.player.position
	j.travel_dash()
	assert(j.dash_range>1. and j.dash_range<2.)
	for i in 22: await physics_frame
	assert(absf(j.player.position.distance_to(origin)-j.dash_range)<.05)
	print("KINETICS PASS")
	quit()
