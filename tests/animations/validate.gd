extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var cues := []
	var actor = preload("res://animations/animation_manager.gd").new()
	root.add_child(actor)
	actor.cue.connect(func(clip, event): cues.append([String(clip),String(event)]))
	for character in actor.ROSTER:
		var count := 0
		for low in [false,true]:
			assert(actor.equip(character,low))
			var rig: Skeleton3D = actor.rig
			var mesh: MeshInstance3D = rig.find_children("*","MeshInstance3D",true,false)[0]
			assert(mesh.skin != null)
			var weapon := rig.find_bone("Weapon")
			assert(weapon >= 0 and rig.get_bone_parent(weapon) == rig.find_bone("Hand.R"))
			var size := 0
			for i in mesh.mesh.get_surface_count():
				size += mesh.mesh.surface_get_array_len(i)
			if low:
				assert(size < count)
			count = size
			var clips: PackedStringArray = actor.player.get_animation_list()
			assert(clips.size() >= 29 and character+"Ultimate" in clips)
			if actor.ROSTER.find(character) >= 8:
				assert(actor.play("Transform"))
				actor.player.advance(0)
				var mantle := rig.find_bone("Mantle")
				var initial := rig.get_bone_pose_scale(mantle)
				actor.player.seek(actor.player.current_animation_length, true)
				assert(rig.get_bone_pose_scale(mantle).x > 2 * initial.x)
			for clip in clips:
				assert(actor.play(clip))
				actor.player.advance(0)
				var start := []
				var changed := false
				var hand := rig.find_bone("Hand.R")
				cues.clear()
				for sample in range(13):
					if sample == 12 and clip in actor.EVENTS:
						actor.player.advance(actor.player.current_animation_length * 0.09)
					else:
						actor.player.seek(actor.player.current_animation_length*sample/12.0,true)
					actor._process(0)
					for bone in rig.get_bone_count():
						var pose := rig.get_bone_global_pose(bone)
						assert(pose.is_finite(),character + "/" + clip)
						if sample == 0:
							start.append(pose)
						elif not pose.is_equal_approx(start[bone]):
							changed = true
					var grip := rig.get_bone_global_pose(weapon)
					assert(grip.origin.distance_to(rig.get_bone_global_pose(hand).origin)<.001)
				assert(changed,character + "/" + clip)
				var expected = actor.EVENTS.get(clip, {}).values()
				assert(cues.size() == expected.size(),clip)
				for index in expected.size():
					assert(cues[index] == [clip,expected[index]])
			actor.play("Walk")
			actor.player.advance(0)
			await process_frame
			await process_frame
			var a := mesh.bake_mesh_from_current_skeleton_pose()
			actor.player.advance(.21)
			await process_frame
			await process_frame
			var b := mesh.bake_mesh_from_current_skeleton_pose()
			var change := 0.0
			for i in a.get_surface_count():
				var first = a.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				var second = b.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				for j in first.size():
					change = maxf(change,first[j].distance_to(second[j]))
			assert(change > .05 and change < 2)
			print(character," low=",low," vertices=",size," clips=",clips.size()," delta=",change)
	quit()
