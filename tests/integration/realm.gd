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

func walk_to(id,p):
	j.player.position=j.center(id)+p+Vector3.UP*.065
	j.stream(j.player.position)
	j.player.velocity=Vector3.ZERO
	j.yaw=0.
	j.shoulder.initialized=false
	j.orbit()
	for i in 3: await physics_frame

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
	await shot("01-hana")
	j.start_duel(0,j.player.position)
	assert(not j.fight)
	await walk_to(8,Vector3(3.65,0,2.3))
	j.command(KEY_E)
	assert(j.journey.data.berry==2)
	await walk_to(8,Vector3(-3.8,0,20))
	j.command(KEY_E)
	assert(j.journey.data.timber==1 and j.journey.points()==1)
	await walk_to(8,Vector3(-4.7,0,-.98))
	j.command(KEY_E)
	assert(is_instance_valid(j.focus) and j.trade_role(j.focus)=="elf")
	j.command(KEY_1)
	assert(j.journey.data.timber==0 and j.journey.data.coins==17)
	await shot("02-stall")
	j.command(KEY_J)
	j.command(KEY_1)
	assert("Windstep" in j.journey.data.skills and j.journey.points()==0)
	j.command(KEY_2)
	assert(j.journey.data.skills.size()==1)
	j.command(KEY_B)
	assert(j.journey.data.hp==93)
	await shot("03-pack")
	j.command(KEY_J)
	j.command(KEY_2)
	j.command(KEY_F5)
	assert(j.note=="Snapshot saved.")
	j.command(KEY_3)
	j.command(KEY_F9)
	assert(j.selected==1 and j.champion.exploring and j.journey.data.skills==["Windstep"])
	j.command(KEY_1)
	await walk_to(8,Vector3(0,0,-12))
	j.pitch=.075
	j.shoulder.initialized=false
	j.orbit()
	await shot("04-dawnkeep")
	await walk_to(8,Vector3(0,0,-28.))
	j.command(KEY_E)
	assert(j.room and j.room.palace and not j.fight)
	await shot("08-hall")
	input(KEY_ESCAPE)
	await walk_to(8,Vector3(7.0,0,7.))
	j.command(KEY_E)
	assert(j.room and not j.room.palace and not j.fight)
	j.player.position=j.room.global_position+Vector3(0,.08,-2.)
	j.command(KEY_E)
	assert(j.journey.data.hp==100)
	input(KEY_ESCAPE)
	assert(not j.room)
	await walk_to(4,Vector3(0,0,-29))
	assert(j.fight==null)
	j.command(KEY_E)
	assert(j.fight and not j.seal_duel and j.enemy.id=="Warden")
	assert(j.player.position.y>40 and j.vault and not j.champion.exploring)
	await shot("05-door")
	input(KEY_ESCAPE)
	assert(not j.fight and j.player.position.y<1 and j.champion.exploring)
	await walk_to(0,Vector3(0,0,-26.6))
	j.command(KEY_E)
	assert(not j.fight)
	await shot("06-hollow")
	await walk_to(0,Vector3(0,0,-29))
	assert(not j.fight)
	j.command(KEY_E)
	assert(j.fight and j.seal_duel and j.enemy.id=="Kuroha")
	await shot("07-duel")
	j.end_duel(false)
	assert(j.journey.data.stage==0)
	print("OPEN WORLD PASS")
	quit()
