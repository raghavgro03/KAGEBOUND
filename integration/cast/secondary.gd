extends SkeletonModifier3D

# All offsets are temporary SkeletonModifier poses. The imported tracks stay intact.
var actor
var body
var previous: Vector3
var last_velocity := Vector3.ZERO
var sway := Vector2.ZERO
var speed := Vector2.ZERO
var clock := 0.
var hair: int
var silk: int
var legs := []
var close := false

func bind(source):
	actor = source
	body = actor.get_parent()
	previous = actor.global_position
	var rig = actor.rig
	hair = rig.find_bone("Hair")
	silk = rig.find_bone("Silk")
	if body is CharacterBody3D:
		for side in [".L",".R"]:
			legs.append({"hip":rig.find_bone("Leg"+side),"knee":rig.find_bone("Knee"+side),
				"heel":rig.find_bone("Foot"+side),"rise":0.,"normal":Vector3.UP})

func _physics_process(dt):
	if not is_instance_valid(actor) or not actor.is_visible_in_tree():
		close = false
		return
	var camera = get_viewport().get_camera_3d()
	close = camera!=null and camera.global_position.distance_squared_to(actor.global_position)<324.
	if not close: return
	var velocity = (actor.global_position-previous)/maxf(dt,.0001)
	previous = actor.global_position
	if velocity.length()>18.:
		velocity = Vector3.ZERO
		last_velocity = Vector3.ZERO
	var impulse = actor.global_basis.orthonormalized().inverse()*(last_velocity-velocity)
	last_velocity = velocity
	clock += dt
	speed += Vector2(impulse.z,impulse.x).limit_length(6.)*.19
	var wind = float(get_tree().get_meta("kage_breeze",.75))
	var desired = Vector2(.016*velocity.length()+.035*sin(clock*3.1)*wind,.046*sin(clock*2.2)*wind)
	var step = minf(dt,.035)
	speed += ((desired-sway)*82.-speed*13.)*step
	sway = (sway+speed*step).limit_length(.22)
	if legs.is_empty(): return
	var grounded = body.is_on_floor() and actor.player.current_animation in ["Idle","Walk"]
	var rig = get_skeleton()
	for leg in legs:
		var delta := 0.
		var normal := Vector3.UP
		if grounded:
			var foot = rig.to_global(rig.get_bone_global_pose(leg.heel).origin)
			var query = PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.25,foot-Vector3.UP*.4)
			query.exclude = [body.get_rid()]
			var hit = body.get_world_3d().direct_space_state.intersect_ray(query)
			if hit and hit.normal.y>.7:
				delta = clampf(hit.position.y-body.global_position.y,-.12,.16)
				normal = (rig.global_basis.inverse()*hit.normal).normalized()
		leg.rise = lerpf(leg.rise,delta,1.-exp(-24.*dt))
		leg.normal = leg.normal.lerp(normal,1.-exp(-18.*dt)).normalized()

func _process_modification_with_delta(_delta: float) -> void:
	if not close: return
	var rig := get_skeleton()
	if hair>=0:
		rig.set_bone_pose_rotation(hair,rig.get_bone_pose_rotation(hair)*Quaternion.from_euler(Vector3(sway.x,0,sway.y)))
	if silk>=0:
		rig.set_bone_pose_rotation(silk,rig.get_bone_pose_rotation(silk)*Quaternion.from_euler(Vector3(-sway.x*.78,0,sway.y*.65)))
	for leg in legs:
		if absf(leg.rise)>.002 or leg.normal.y<.999:
			place(rig,leg)

func place(rig: Skeleton3D,leg):
	var hip := rig.get_bone_global_pose(leg.hip)
	var knee := rig.get_bone_global_pose(leg.knee)
	var foot := rig.get_bone_global_pose(leg.heel)
	var target = foot.origin+Vector3.UP*leg.rise
	var a := hip.origin.distance_to(knee.origin)
	var b := knee.origin.distance_to(foot.origin)
	var d := clampf(hip.origin.distance_to(target),absf(a-b)+.001,a+b-.001)
	var axis := hip.origin.direction_to(target)
	var pole := (knee.origin-hip.origin).slide(axis).normalized()
	if pole.is_zero_approx(): return
	var x := (d*d+a*a-b*b)/(2*d)
	var joint := hip.origin+axis*x+pole*sqrt(maxf(0,a*a-x*x))
	hip.basis = Basis(Quaternion(hip.origin.direction_to(knee.origin),hip.origin.direction_to(joint)))*hip.basis
	rig.set_bone_global_pose(leg.hip,hip)
	knee = rig.get_bone_global_pose(leg.knee)
	var heel := rig.get_bone_global_pose(leg.heel).origin
	knee.basis = Basis(Quaternion(knee.origin.direction_to(heel),knee.origin.direction_to(target)))*knee.basis
	rig.set_bone_global_pose(leg.knee,knee)
	foot.origin = rig.get_bone_global_pose(leg.heel).origin
	foot.basis = Basis(Quaternion(Vector3.UP,leg.normal))*foot.basis
	rig.set_bone_global_pose(leg.heel,foot)
