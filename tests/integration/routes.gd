extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var main = load("res://world.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	assert(main.state=="title")
	assert(main.cam.environment==main.visuals.gfx.env)
	for kind in ["Camera3D","DirectionalLight3D","CanvasLayer"]:
		assert(main.find_children("*",kind,true,false).size()==1)
	var patches = main.visuals.gfx.patches
	assert(patches.size()>=2 and patches[0].multimesh!=patches[1].multimesh)
	assert(patches[0].multimesh.mesh==patches[1].multimesh.mesh)
	for road in main.land.get_children():
		var paving = 0
		for part in road.get_children():
			if part is MultiMeshInstance3D and part.visible and main.materials.find_key(part.material_override) in ["bba795","ad9c94","cdbba5"]:
				paving += part.multimesh.instance_count
		assert(paving==120 and road.has_node("CampaignArt"))
	assert(main.hero.get_node("Costume").rig.get_bone_count()>9)
	for foe in main.foes:
		var cast = foe.p.get_node("Costume")
		assert(cast.rig.get_bone_count()==57 and cast.play("Transform"))
		assert(cast.player.assigned_animation=="Rise")
	var art=main.land.get_child(0).get_node("CampaignArt")
	for low in [true,false]:
		main.quality(low)
		var roofs=0
		for b in art.get_children():
			if b.get_meta("piece","")=="Roof":
				roofs+=1
				assert((b.visibility_range_end_margin==0)==(b.get_meta("lod")==0))
				if b.get_meta("lod")==0:
					assert(b.visible!=low)
				else:
					assert(b.visible and b.visibility_range_begin==(0 if low else 19))
		assert(roofs>0)
	main.visuals.gfx.set_wind(Vector2(0,1),1.25)
	for surface in ["foliage","canopy","water"]:
		assert(main.visuals.gfx.surfaces[surface].get_shader_parameter("wind_dir")==Vector2(0,1))
	var costume=main.hero.get_node("Costume")
	assert(costume.play("Walk"))
	costume.player.advance(.2)
	var phase=costume.player.current_animation_position
	costume.update_walk_speed(7,.1)
	assert(costume.player.get_playing_speed()>1)
	assert(is_equal_approx(phase,costume.player.current_animation_position))
	costume.play("Idle")
	main.key(KEY_ENTER)
	main.key(KEY_F7)
	assert(main.shoulder.tracking and main.yaw==0)
	main.key(KEY_C)
	assert(not main.shoulder.tracking)
	var pad=InputEventJoypadButton.new()
	pad.button_index=JOY_BUTTON_RIGHT_STICK
	pad.pressed=true
	main.yaw=1.2
	main._input(pad)
	assert(main.yaw==0 and main.distance==3)
	main.strike(1,.1)
	assert(main.shoulder.kick==0)
	main.strike(1,10)
	assert(main.shoulder.kick>0)
	assert(reload_current_scene()==OK)
	await scene_changed
	assert(current_scene.state=="title")
	current_scene.key(KEY_J)
	await scene_changed
	var j = current_scene
	for i in 10: await physics_frame
	assert(j.champion.visible and j.shoulder.length_m>2.8)
	assert(j.find_children("*","Camera3D",true,false).size()==1)
	assert(j.find_children("*","DirectionalLight3D",true,false).size()==1)
	assert(j.find_children("*","CanvasLayer",true,false).size()==3)
	assert(j.party is CanvasLayer and not j.party.panel.visible)
	var lan=InputEventKey.new()
	lan.keycode=KEY_F8
	lan.pressed=true
	j._input(lan)
	assert(j.party.panel.visible)
	j._input(lan)
	assert(not j.party.panel.visible)
	var skies=j.find_children("*","WorldEnvironment",true,false)
	assert(skies.size()==1 and skies[0].environment==j.camera.environment)
	assert(j.camera.environment==j.gfx.env)
	assert(j.champion.model.scene_file_path.begins_with("res://integration/cast/Ren"))
	var ev = InputEventKey.new()
	ev.keycode = KEY_V
	ev.pressed = true
	j.zoom = 6
	j._input(ev)
	assert(j.zoom==3.0)
	j.zoom=5
	j._input(pad)
	assert(j.zoom==3 and not j.shoulder.tracking)
	pad.pressed=false
	j.zoom=4
	j._input(pad)
	assert(j.zoom==4)
	j.player.position = j.center(0)+Vector3(0,.05,-29)
	j.stream(j.player.position)
	for i in 3: await physics_frame
	j.command(KEY_E)
	assert(j.fight and j.enemy.id=="Kuroha")
	assert(j.fight.contact_confirmed.get_connections().size()==1)
	var contacts = []
	j.feedback.camera_impact.connect(func(amount,event): contacts.append([amount,event.outcome]))
	j.player.position = j.enemy.body.position+Vector3.BACK*1.6
	j.hero.face(j.enemy.body.position)
	j.enemy.face(j.player.position)
	var health = j.hero.hp
	assert(j.fight.act(j.hero,"block"))
	j.fight.resolve(j.enemy,j.hero)
	assert(contacts.size()==1 and contacts[0][1]=="parry" and contacts[0][0]>0)
	assert(j.hero.hp==health and j.champion.player.assigned_animation=="Parry")
	assert(j.champion.player.speed_scale==0 and j.guardian.player.speed_scale==0)
	for i in 8: j.feedback._process(1.0/60)
	assert(j.champion.player.speed_scale==1 and j.guardian.player.speed_scale==1)
	j.fight.act(j.hero,"release")
	assert(j.fight.act(j.hero,"light"))
	assert(j.feedback.views[j.hero].clip=="Cut1")
	j.enemy.stun=3
	for expected in ["Cut2","Cut3"]:
		for i in 10: j.fight.advance(1.0/60)
		assert(j.fight.act(j.hero,"light"))
		for i in 13: j.fight.advance(1.0/60)
		assert(j.feedback.views[j.hero].clip==expected)
	j.end_duel(false)
	assert(j.champion.player.speed_scale==1)
	print("RIGGED PARRY PASS")
	ev.keycode = KEY_ESCAPE
	j._input(ev)
	assert(j.confirm_exit)
	ev.keycode=KEY_Q
	j._input(ev)
	await scene_changed
	assert(current_scene.scene_file_path=="res://realm.tscn")
	print("TITLE / RELOAD / JOURNEY PASS")
	quit()
