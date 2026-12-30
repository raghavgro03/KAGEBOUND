extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var slot=int(OS.get_cmdline_user_args()[0])
	var game=load("res://journey.tscn").instantiate()
	root.add_child(game)
	game.switch_hero(slot)
	game.player.position.x=slot*1.25-1.875
	if slot==0:
		game.party.host()
		print("HOST READY")
	else: game.party.start("127.0.0.1")
	var deadline=Time.get_ticks_msec()+60000
	var complete=false
	while Time.get_ticks_msec()<deadline:
		await process_frame
		var seen=[game.selected]
		for ally in game.party.allies.values():
			if ally.avatar and ally.avatar.visible:
				seen.append(game.champion.ROSTER.find(ally.avatar.outfit))
		seen.sort()
		if not complete and seen==[0,1,2,3]:
			complete=true
			print("FOUR VISIBLE ",slot)
			if slot==3:
				await create_timer(2.).timeout
				game.party.stop()
				print("LEAVE PASS")
				quit()
				return
		if complete and seen==[0,1,2] and game.party.allies.size()==2:
			print("RELAY PASS ",slot)
			await create_timer(1.5 if slot==0 else .5).timeout
			quit()
			return
	push_error("Party check timed out for %d"%slot)
	quit(1)
