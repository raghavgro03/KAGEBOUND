extends SceneTree

const SPEED := .46
const TRAVEL := {"Walk":Vector3.FORWARD,"Backstep":Vector3.BACK,"StrafeLeft":Vector3.LEFT,"StrafeRight":Vector3.RIGHT}
const CLIPS := ["Idle","Walk","Backstep","StrafeLeft","StrafeRight","Cut1","Cut2","Cut3","Parry","Hit","Dodge","Recovery"]
var faults := 0

func check(ok: bool, reason: String):
	if not ok:
		push_error(reason)
		faults += 1

func _initialize():
	run.call_deferred()

# Build immutable acceleration structures once per model. Transform the blade
# into each rigid skin island's rest space, leaving blended triangles out.
func rigid_surfaces(mesh: MeshInstance3D, rig: Skeleton3D, arrays: Array) -> Dictionary:
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var stride := weights.size()/vertices.size()
	var groups := {}
	for i in range(0,ids.size(),3):
		var a := ids[i]*stride
		var b := ids[i+1]*stride
		var c := ids[i+2]*stride
		if minf(weights[a],minf(weights[b],weights[c]))<.9999:
			continue
		var bind := joints[a]
		if bind!=joints[b] or bind!=joints[c]:
			continue
		if not groups.has(bind):
			groups[bind]=[]
		var bucket: Array = groups[bind]
		bucket.append(vertices[ids[i]])
		bucket.append(vertices[ids[i+1]])
		bucket.append(vertices[ids[i+2]])
	var surfaces := {}
	for bind in groups:
		var bone := rig.find_bone(mesh.skin.get_bind_name(bind))
		if bone<0:
			bone=mesh.skin.get_bind_bone(bind)
		check(bone>=0,"unmapped skin bind")
		if bone<0:
			continue
		var label := rig.get_bone_name(bone)
		if label=="Weapon" or label.begins_with("Finger") or label.begins_with("Hand"):
			continue
		var triangles := TriangleMesh.new()
		check(triangles.create_from_faces(PackedVector3Array(groups[bind])),"bad triangle set")
		surfaces[bone]=[triangles,mesh.skin.get_bind_pose(bind).affine_inverse()]
	check(surfaces.size()>=8,"too few rigid islands")
	return surfaces

func run():
	var actor = preload("res://animations/animation_manager.gd").new()
	root.add_child(actor)
	var cues := []
	actor.cue.connect(func(clip,event): cues.append([String(clip),String(event)]))
	var actors := OS.get_cmdline_user_args()
	if actors.is_empty():
		actors = PackedStringArray(actor.ROSTER + ["Sentry","Ronin","Warden"])
	for who in actors:
		var count := 0
		for low in [false,true]:
			if not actor.equip_forest(who,low):
				check(false,who+" unavailable")
				continue
			var mesh: MeshInstance3D = actor.rig.find_children("*","MeshInstance3D",true,false)[0]
			var arrays = mesh.mesh.surface_get_arrays(0)
			var weights = arrays[Mesh.ARRAY_WEIGHTS]
			var size: int = arrays[Mesh.ARRAY_VERTEX].size()
			check(not low or size<count,"LOD reduction")
			count = size
			var influence: int = weights.size()/size
			var error := 0.0
			for i in size:
				var total := 0.0
				for j in influence:
					total += weights[i*influence+j]
				error = maxf(error,absf(total-1))
			check(error<.001,"weight normalization")
			check(actor.rig.get_bone_count()==57,"bone count")
			check(actor.perform("Cut1",.4,0),"timing")
			cues.clear()
			for step in 26:
				actor.player.advance(1.0/60)
				actor._process(0)
			check(cues==[["Cut1","trail_open"],["Cut1","trail_close"]] and not actor.player.is_playing(),"duration or cues")
			var surfaces := rigid_surfaces(mesh,actor.rig,arrays)
			for fps in [30,60]:
				var slip := 0.0
				var reach := 0.0
				var finger_max := 0.0
				var jump := 0.0
				var drift := 0.0
				var strikes := 0
				var seam := 0.0
				var scale_error := 0.0
				var clearance := INF
				var contact := 0.0
				var mount_drift := 0.0
				var hips: int = actor.rig.find_bone("Hips")
				var rig: Skeleton3D = actor.rig
				var rest_mount: Transform3D = rig.get_bone_global_rest(hips).affine_inverse() * Transform3D(Basis.IDENTITY,Vector3(-.249,1.032,-.09))
				for clip in CLIPS:
					check(actor.perform(clip,0,0),"missing "+clip)
					actor.player.advance(0)
					var n := roundi(actor.player.current_animation_length*fps)
					var plants := {}
					var start: Array[Transform3D] = []
					var sweep: Array[Vector3] = []
					for i in n+1:
						var t: float = float(i)/fps
						actor.player.seek(t,true)
						var grip: Transform3D = actor.socket_world("Weapon")
						var off: Transform3D = actor.socket_world("Support")
						var tip: Transform3D = actor.socket_world("Tip")
						# Clearance proxies are deliberately conservative in the torso core.
						# Exclude the hilt and the intended hand-to-grip contact.
						var edge := grip.origin.lerp(tip.origin,.13)
						for bone in surfaces:
							var item: Array = surfaces[bone]
							var local: Transform3D = item[1] * rig.get_bone_global_pose(bone).affine_inverse()
							if not item[0].intersect_segment(local*edge,local*tip.origin).is_empty():
								strikes += 1
								if strikes==1:
									print("Blade intersects ",who," ",clip," ",t," ",rig.get_bone_name(bone))
						var head: Vector3 = actor.socket_world("Head").origin
						var chest: Vector3 = actor.socket_world("Chest").origin
						var throat: Vector3 = actor.socket_world("Neck").origin
						var nearest := Geometry3D.get_closest_point_to_segment(head,edge,tip.origin)
						var body := Geometry3D.get_closest_points_between_segments(edge,tip.origin,chest,throat)
						clearance = minf(clearance,minf(nearest.distance_to(head)-.115,body[0].distance_to(body[1])-.135))
						clearance = minf(clearance,minf(edge.y,tip.origin.y)-.02)
						var mouth: Transform3D = actor.socket_world("Scabbard")
						var local_mount := rig.get_bone_global_pose(hips).affine_inverse()*rig.global_transform.affine_inverse()*mouth
						mount_drift = maxf(mount_drift,local_mount.origin.distance_to(rest_mount.origin))
						for b in rig.get_bone_count():
							var pose := rig.get_bone_global_pose(b)
							if not pose.is_finite():
								check(false,"invalid pose")
								quit(1)
								return
							scale_error=maxf(scale_error,pose.basis.get_scale().distance_to(Vector3.ONE))
							if i==0:
								start.append(pose)
							elif i==n and clip in actor.LOOPS:
								seam=maxf(seam,pose.origin.distance_to(start[b].origin))
								seam=maxf(seam,pose.basis.x.distance_to(start[b].basis.x))
								seam=maxf(seam,pose.basis.y.distance_to(start[b].basis.y))
						if clip.begins_with("Cut"):
							sweep.append(tip.origin)
						if i==0 and clip=="Idle":
							var h: float = actor.socket_world("Head").origin.y
							check(h>1.48 and h<1.76 and tip.origin.z<grip.origin.z,"scale or facing")
						check(absf(grip.basis.determinant()-1)<.001 and absf(tip.origin.distance_to(grip.origin)-.922)<.002,"blade frame")
						for side in [".R",".L"]:
							var socket := grip if side==".R" else off
							var wrist: Vector3 = actor.socket_world("Hand"+side).origin
							# The hand origin is at the wrist. Calibrate against the palm radius.
							var sign_x := 1 if side==".R" else -1
							var expected := socket.origin+socket.basis.x*.061*sign_x-socket.basis.y*.067
							reach = maxf(reach,wrist.distance_to(expected))
							for digit in range(2,6):
								var phalanx: Vector3 = socket.affine_inverse()*actor.socket_world("Finger%d_3%s"%[digit,side]).origin
								finger_max=maxf(finger_max,Vector2(phalanx.x,phalanx.y).length())
							var foot: Vector3 = actor.socket_world("Foot"+side).origin
							var direction: Vector3 = TRAVEL.get(clip,Vector3.ZERO)
							if direction==Vector3.ZERO or (t<=.5 if side==".R" else t>=.5):
								var ground := foot+direction*SPEED*t
								if not plants.has(side):
									plants[side]=ground
								slip=maxf(slip,ground.distance_to(plants[side]))
						drift=maxf(drift,actor.socket_world("Root").origin.length())
					if clip.begins_with("Cut"):
						var mid: float = actor.player.current_animation_length*.5
						actor.player.seek(mid,true)
						var point: Vector3 = actor.socket_world("Tip").origin
						contact=maxf(contact,absf(point.x))
						var delta := sweep[ceili(n*.5)+1]-sweep[floori(n*.5)-1]
						check(point.z < -1.4 and point.y>1.1 and point.y<1.5,clip+" midpoint")
						check((clip=="Cut1" and delta.x<-.12) or (clip=="Cut2" and delta.x>.12) or (clip=="Cut3" and delta.y<-.12),clip+" crossing direction")
					actor.player.seek(actor.player.current_animation_length*.48,true)
					actor.perform("Idle",0,.30)
					var last: Vector3 = actor.socket_world("Weapon").origin
					for i in ceili(.34*fps):
						actor.player.advance(1.0/fps)
						var now: Vector3 = actor.socket_world("Weapon").origin
						var off_hand: Transform3D = actor.socket_world("Support")
						var off_target := off_hand.origin-off_hand.basis.x*.061-off_hand.basis.y*.067
						reach=maxf(reach,off_target.distance_to(actor.socket_world("Hand.L").origin))
						jump=maxf(jump,last.distance_to(now))
						last=now
				print(who," low=",low," fps=",fps," verts=",size," weights=",error," slip=",slip," grip=",reach," transition=",jump," root=",drift," phalanx_radius=",finger_max," seam=",seam," scale_error=",scale_error," clearance=",clearance," contact=",contact," mount=",mount_drift," blade_hits=",strikes)
				check(strikes==0 and clearance>0 and mount_drift<.001 and scale_error<.001 and contact<.001 and seam<.001,"clearance, scale, socket or loop")
				check(finger_max<.035 and slip<.001 and reach<.001 and drift<.001 and jump<.09,"motion tolerance")
	quit(1 if faults else 0)
