extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var main = load("res://world.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	assert(main.state=="title")
	for road in main.land.get_children():
		var paving = 0
		for part in road.get_children():
			if part is MultiMeshInstance3D and part.visible and main.materials.find_key(part.material_override) in ["bba795","ad9c94","cdbba5"]:
				paving += part.multimesh.instance_count
		assert(paving==120 and road.has_node("CampaignArt"))
	assert(main.hero.get_node("Costume").rig.get_bone_count()>9)
	assert(main.foes[2].p.get_node("Costume").player.has_animation("Transform"))
	main.key(KEY_ENTER)
	main.key(KEY_F7)
	assert(main.shoulder.tracking and main.yaw==0)
	main.key(KEY_C)
	assert(not main.shoulder.tracking)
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
	var ev = InputEventKey.new()
	ev.keycode = KEY_V
	ev.pressed = true
	j.zoom = 6
	j._input(ev)
	assert(j.zoom==3.0)
	ev.keycode = KEY_ESCAPE
	j._input(ev)
	await scene_changed
	assert(current_scene.state=="title")
	print("TITLE / RELOAD / JOURNEY PASS")
	quit()
