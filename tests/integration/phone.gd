extends SceneTree

func _initialize():
	call_deferred("run")

func finger(id,pos,pressed):
	var ev=InputEventScreenTouch.new()
	ev.index=id
	ev.position=pos
	ev.pressed=pressed
	root.push_input(ev,true)

func tap(x,y,id=2):
	finger(id,Vector2(x,y),true)
	finger(id,Vector2(x,y),false)

func drag(id,pos,relative):
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=pos
	e.relative=relative
	root.push_input(e,true)

func shot(tag):
	print("CHECK ",tag)
	if DisplayServer.get_name()=="headless": return
	for i in 2: await RenderingServer.frame_post_draw
	var code=root.get_texture().get_image().save_jpg("user://"+tag+".jpg",.94)
	assert(code==OK)

func run():
	var road=load("res://world.tscn").instantiate()
	root.add_child(road)
	current_scene=road
	var control=road.get_node("Phone")
	assert(road.lightweight and road.visuals.gfx.quality==0)
	await process_frame
	await shot("phone-title")
	tap(99,484)
	assert(road.gallery)
	tap(1160,350)
	tap(1170,62)
	assert(not road.gallery)
	tap(250,355)
	assert(road.state=="play")
	await shot("phone-road")
	finger(0,Vector2(170,536),true)
	drag(0,Vector2(170,430),Vector2(0,-106))
	assert(road.pad.move.y<-.9 and road.pad.sprint)
	finger(1,Vector2(731,344),true)
	drag(1,Vector2(761,344),Vector2(30,0))
	assert(road.yaw<-.1)
	tap(1173,386)
	assert(road.roll>0 and road.dash.z<-.9)
	tap(1180,65)
	assert(paused and not road.pad.sprint and road.pad.move.is_zero_approx())
	await shot("phone-menu")
	tap(846,287)
	assert(road.visuals.gfx.quality==1 and road.lightweight)
	tap(663,197)
	assert(not paused)
	for i in 21: await physics_frame
	tap(897,61)
	assert(road.chosen==1)
	tap(1132,550)
	assert(road.swing>0)
	tap(1181,51)
	tap(620,515)
	await scene_changed
	tap(239,423)
	await scene_changed
	var j=current_scene
	for i in 5: await physics_frame
	assert(j.champion.simplified)
	await shot("phone-hana")
	tap(773,68)
	assert(j.panel.visible)
	await shot("phone-map")
	tap(1158,52)
	assert(not j.panel.visible)
	tap(1160,138)
	assert(j.journal)
	tap(877,566)
	assert(not j.journal)
	tap(1180,60)
	tap(433,435)
	assert(not paused and j.note=="Snapshot saved.")
	tap(960,589)
	assert(j.evade_left>0)
	for i in 22: await physics_frame
	j.player.position=j.center(0)+Vector3(0,.05,-29)
	j.stream(j.player.position)
	for i in 5: await physics_frame
	tap(1131,540)
	assert(j.fight)
	await shot("phone-duel")
	finger(3,Vector2(969,601),true)
	assert(j.hero.guard)
	finger(3,Vector2(969,601),false)
	assert(not j.hero.guard)
	tap(1173,386)
	assert(j.hero.roll>0)
	tap(1175,61)
	tap(655,520)
	assert(not j.fight and not paused)
	print("PHONE PASS")
	quit()
