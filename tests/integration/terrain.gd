extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var body := CharacterBody3D.new()
	root.add_child(body)
	var actor = preload("res://integration/cast/actor.gd").new()
	body.add_child(actor)
	assert(actor.equip("Ren"))
	actor.player.advance(0)
	var rig = actor.rig
	var modifier = rig.get_child(-1)
	assert(modifier.legs.size()==2)
	for leg in modifier.legs:
		var foot = rig.get_bone_global_pose(leg.heel)
		var start = rig.get_bone_global_pose(leg.hip).origin
		var knee = rig.get_bone_global_pose(leg.knee).origin
		leg.rise = .095
		leg.normal = Vector3(.13,1,.04).normalized()
		modifier.place(rig,leg)
		var raised = rig.get_bone_global_pose(leg.heel)
		var joint = rig.get_bone_global_pose(leg.knee).origin
		assert(raised.origin.distance_to(foot.origin+Vector3.UP*leg.rise)<.002)
		assert(absf(joint.distance_to(start)-knee.distance_to(start))<.001)
		assert(absf(joint.distance_to(raised.origin)-knee.distance_to(foot.origin))<.001)
		assert(raised.basis.is_finite())
	print("TWO LEG SOLVER PASS")
	quit()
