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

func run():
	var actor = preload("res://integration/cast/actor.gd").new()
	root.add_child(actor)
	actor.rotation.y = PI # Compensate for host-facing adapter.
	var cues := []
	actor.cue.connect(func(clip,event): cues.append([String(clip),String(event)]))
	var actors := OS.get_cmdline_user_args()
	if actors.is_empty():
		actors = PackedStringArray(actor.ROSTER + ["Sentry","Ronin","Warden"])
	for who in actors:
		var count := 0
		for low in [false,true]:
			if not actor.equip(who,low):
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
			for fps in [30,60]:
				var slip := 0.0
				var reach := 0.0
				var finger_max := 0.0
				var jump := 0.0
				var drift := 0.0
				for clip in CLIPS:
					check(actor.perform(clip,0,0),"missing "+clip)
					actor.player.advance(0)
					var n := roundi(actor.player.current_animation_length*fps)
					var plants := {}
					for i in n+1:
						var t: float = float(i)/fps
						actor.player.seek(t,true)
						var grip: Transform3D = actor.socket_world("Weapon")
						var off: Transform3D = actor.socket_world("Support")
						var tip: Transform3D = actor.socket_world("Tip")
						if i==0 and clip=="Idle":
							var h: float = actor.socket_world("Head").origin.y
							check(absf(h-(actor.height_m-.23))<.045 and tip.origin.z<grip.origin.z,"scale or facing")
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
				print(who," low=",low," fps=",fps," verts=",size," weights=",error," slip=",slip," grip=",reach," transition=",jump," root=",drift," phalanx_radius=",finger_max)
				check(finger_max<.035 and slip<.001 and reach<.001 and drift<.001 and jump<.09,"motion tolerance")
	quit(1 if faults else 0)
