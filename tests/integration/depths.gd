extends SceneTree

func _initialize():
	call_deferred("run")

func shot(tag):
	if "--capture" not in OS.get_cmdline_user_args(): return
	for n in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("user://"+tag+".jpg",.96)

func run():
	var games=[]
	for i in 2:
		var game=load("res://journey.tscn").instantiate()
		root.add_child(game)
		games.append(game)
		game.player.position=game.center(0)+Vector3(0,.08,-29)
		game.stream(game.player.position)
		game.yaw=0
		game.shoulder.initialized=false
		game.orbit()
		for n in 5: await physics_frame
		game.command(KEY_G)
		assert(game.room and game.room.region==0)
		var p=game.room.move_local(Vector3(0,.08,-9),Vector3(0,0,-10))
		assert(p.z>=-14.51)
		assert(game.room.move_local(Vector3(0,.08,1),Vector3(8,0,0)).x<=2.001)
		if i==0:
			for n in 5: await physics_frame
			await shot("tunnel")
			game.party.host()
		else:
			game.player.position.x+=1.2
			game.switch_hero(1)
			game.party.start("127.0.0.1")
	for n in 180:
		await process_frame
		if games[0].party.received>1 and games[1].party.received>1: break
	for i in 2:
		var g=games[i]
		assert(g.party.received>0 and g.party.allies.values()[0].avatar.visible)
		assert(g.party.allies.values()[0].avatar.outfit==g.champion.ROSTER[1-i])
		g.player.position=g.room.global_position+g.room.SITES[i]+Vector3(0,.08,1.6)
		g.command(KEY_E)
	for n in 60:
		await process_frame
		if games[0].room.seals==3 and games[1].room.seals==3: break
	for g in games:
		assert(g.room.seals==3 and not g.room.gate.visible)
		g.player.position=g.room.global_position+Vector3(0,.08,-20)
		var coins=g.journey.data.coins
		g.command(KEY_E)
		assert(g.journey.data.coins==coins+14)
	games[0].command(KEY_E)
	assert(games[0].fight and not games[1].fight)
	games[0].end_duel(false)
	games[0].party.stop()
	games[1].party.stop()
	print("LAN DEPTHS PASS")
	quit()
