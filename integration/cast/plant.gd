extends SkeletonModifier3D

# Render-only solver. Hands are children of Weapon in these rigs, so solve
# the arm chain to the socket-driven wrist, never move the fingers separately.
var actor
var body: CharacterBody3D
var ids := {}
var anchors := [Vector3.ZERO,Vector3.ZERO]
var locked := [false,false]
var ground := [0.,0.]
var slopes := [Vector3.UP,Vector3.UP]
var contact := [false,false]
# Ground samples stay in world space so model bank cannot move a planted foot.
var release := [Vector3.ZERO,Vector3.ZERO]
var pelvis := 0.
var settling := 0.
var landing_strength := 1.
var fall_speed := 0.
var glance := 0.
var momentum := Vector3.ZERO
var previous := Vector3.INF
var velocity := Vector3.ZERO
var lag := Vector3.ZERO
var recovery := 0.
var tuck := 0.
var crouch := 0.
var airborne := false
var windup := 0.
var previous_clip := ""
var last_pose := {}
var spin := {}
var residual := {}
var floor_time := 0.
var queued := 0.
# Reduced-coordinate active ragdoll. Angular displacement and velocity in
# parent space, coupled by damped joints driven toward the animation.
const LINKS = ["Spine","Chest","Neck","Head","Arm.L","Arm.R"]
const PARENTS = [-1,0,1,2,1,1]
var angles := [0.,0.,0.,0.,0.,0.]
var rates := [0.,0.,0.,0.,0.,0.]

func _ready():
	var r=get_skeleton()
	for i in r.get_bone_count(): ids[String(r.get_bone_name(i))]=i
	body=actor.get_parent() as CharacterBody3D

func reset():
	previous_clip=""
	last_pose.clear()
	spin.clear()
	residual.clear()
	locked.fill(false)
	release.fill(Vector3.ZERO)
	slopes.fill(Vector3.UP)
	ground.fill(0.)
	pelvis=0.
	settling=0.
	landing_strength=1.
	fall_speed=0.
	glance=0.
	momentum=Vector3.ZERO
	contact.fill(false)
	angles.fill(0.)
	rates.fill(0.)
	previous=Vector3.INF
	airborne=false
	windup=0.
	queued=0.
	floor_time=0.
	recovery=0.
	tuck=0.
	crouch=0.
	lag=Vector3.ZERO
	velocity=Vector3.ZERO

func impact(force):
	rates[0]+=force*.55
	rates[1]+=force
	rates[4]-=force*.55
	rates[5]-=force*.42

func step_joints(dt):
	var count=ceili(dt*120.)
	for step in count:
		var h=dt/count
		for i in LINKS.size():
			var parent=PARENTS[i]
			var torque=-145.*angles[i]-17.*rates[i]
			if parent>=0:
				var coupling=65.*(angles[parent]-angles[i])+4.*(rates[parent]-rates[i])
				torque+=coupling
				rates[parent]-=coupling*h*.35
			rates[i]=clampf(rates[i]+torque*h,-8.,8.)
		for i in LINKS.size():
			angles[i]=clampf(angles[i]+rates[i]*h,-.32,.32)

func jump_step(dt):
	if body.is_on_floor():
		if airborne:
			recovery=1.
			landing_strength=clampf(fall_speed/6.,.45,1.35)
			impact(1.6*landing_strength)
		fall_speed=0.
		airborne=false
		floor_time=.095
	else:
		fall_speed=maxf(fall_speed,-body.velocity.y)
		floor_time=maxf(0.,floor_time-dt)
	queued=maxf(0.,queued-dt)
	if queued>0 and floor_time>0 and windup<=0:
		queued=0.
		windup=.075
	if windup>0:
		windup=maxf(0.,windup-dt)
		if windup<=0:
			body.velocity.y=6.55
			airborne=true
			floor_time=0.
	if airborne and absf(body.velocity.y)<1.25:
		body.velocity.y+=10.*dt

func _physics_process(dt):
	step_joints(minf(dt,.066))
	var r=get_skeleton()
	if not r or not body: return
	var pos=body.global_position
	if previous.distance_to(pos)>.9:
		reset()
		previous=pos
	var old_speed=velocity.slide(Vector3.UP).length()
	velocity=(pos-previous)/dt
	var planar=velocity.slide(Vector3.UP)
	# Allow braking knees to take the load even on a one-frame input release.
	var braking=clampf((old_speed-planar.length())/8.,0.,1.)
	settling=maxf(settling*exp(-9.*dt),braking)
	momentum=momentum.lerp(planar,1.-exp(-6.5*dt))
	previous=pos
	var local=r.global_basis.inverse()*velocity
	lag=lag.lerp(local,1.-exp(-9.*dt))
	recovery=maxf(0.,recovery-dt*4.5)
	tuck=lerpf(tuck,1. if airborne else 0.,1.-exp(-16.*dt))
	crouch=lerpf(crouch,1. if windup>0 else 0.,1.-exp(-30.*dt))
	var forward=-r.global_basis.z.slide(Vector3.UP).normalized()
	var turn=0.
	if planar.length_squared()>.16 and not actor.relaxed_camera:
		turn=clampf(forward.signed_angle_to(planar.normalized(),Vector3.UP),-.49,.49)
	glance=lerpf(glance,turn,1.-exp(-15.*dt))
	var space=body.get_world_3d().direct_space_state
	var ray=PhysicsRayQueryParameters3D.new()
	ray.exclude=[body.get_rid()]
	ray.collision_mask=body.collision_mask
	for i in 2:
		var foot=r.get_bone_global_pose(ids["Foot"+[".R",".L"][i]])
		var shoe=anchors[i] if locked[i] else r.global_transform*foot.origin
		shoe.y=pos.y
		var heel=probe(space,ray,shoe-forward*.043)
		var toe=probe(space,ray,shoe+forward*.168)
		contact[i]=not airborne and (not heel.is_empty() or not toe.is_empty())
		var height=0.
		var normal=Vector3.UP
		if contact[i]:
			var sample=toe if heel.is_empty() else heel
			normal=sample.normal
			height=sample.position.y-pos.y
			if not heel.is_empty() and not toe.is_empty():
				# The toe can be on a different triangle from the heel.
				# Fit to the heel-to-toe chord while preserving sideways tilt.
				var change=toe.position.y-heel.position.y
				var across=forward.cross(Vector3.UP)
				var n=(toe.normal+heel.normal).normalized()
				normal=(Vector3.UP+across*n.dot(across)/n.y-forward*clampf(change/.211,-.62,.62)).normalized()
				height+=change*(.043/.211)+maxf(0.,change-.13)*.65
		ground[i]=lerpf(ground[i],height,1.-exp(-29.*dt))
		slopes[i]=slopes[i].lerp(normal,1.-exp(-24.*dt)).normalized()
	# Sink into uneven support instead of stretching the downhill leg.
	var support=clampf(minf(ground[0],ground[1]),-.14,.05)
	pelvis=lerpf(pelvis,support,1.-exp(-16.*dt))

func probe(space,ray,point):
	ray.from=point+Vector3.UP*.32
	ray.to=point-Vector3.UP*.38
	var hit=space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y<=.7 or absf(hit.position.y-point.y)>.24:
		return {}
	return hit

func rotate_joint(r,key,axis,amount):
	var pose=r.get_bone_global_pose(ids[key])
	pose.basis=Basis(axis,amount)*pose.basis
	r.set_bone_global_pose(ids[key],pose)

# Law of cosines in the animated bend plane. Keep the original end orientation.
func solve(r,a,b,c,target):
	var upper=r.get_bone_global_pose(ids[a])
	var lower=r.get_bone_global_pose(ids[b])
	var end=r.get_bone_global_pose(ids[c])
	var u=lower.origin-upper.origin
	var v=end.origin-lower.origin
	var axis=upper.origin.direction_to(target)
	var pole=u.slide(axis)
	if pole.length_squared()<.000001 or axis.is_zero_approx(): return
	var d=clampf(target.distance_to(upper.origin),absf(u.length()-v.length())+.0001,u.length()+v.length()-.0001)
	var x=(d*d+u.length_squared()-v.length_squared())/(2.*d)
	var bend=axis*x+pole.normalized()*sqrt(maxf(0.,u.length_squared()-x*x))
	upper.basis=Basis(Quaternion(u.normalized(),bend.normalized()))*upper.basis
	lower.origin=upper.origin+bend
	lower.basis=Basis(Quaternion(v.normalized(),(axis*d-bend).normalized()))*lower.basis
	r.set_bone_global_pose(ids[a],upper)
	r.set_bone_global_pose(ids[b],lower)
	if a.begins_with("Leg"):
		end.origin=upper.origin+axis*d
		r.set_bone_global_pose(ids[c],end)

# Carry angular velocity across transitions with a critically damped offset.
func inertialize(r,clip,dt):
	for key in ["Spine","Chest","Neck","Head","Hair","Silk"]:
		var id=ids[key]
		var q=r.get_bone_pose_rotation(id)
		var last=last_pose.get(key,q)
		if previous_clip!=clip and last_pose.has(key):
			residual[key]=[rotation_vector(last*q.inverse()),spin[key]]
		if residual.has(key):
			var state=residual[key]
			var decay=exp(-31.*dt)
			var j=state[1]+31.*state[0]
			state[0]=(state[0]+dt*j)*decay
			state[1]=(state[1]-31.*dt*j)*decay
			var offset=state[0]
			if offset.length()>.00001:
				q=Quaternion(offset.normalized(),offset.length())*q
				r.set_bone_pose_rotation(id,q.normalized())
			if offset.length()+state[1].length()<.0001: residual.erase(key)
		spin[key]=(rotation_vector(q*last.inverse())/dt).limit_length(7.)
		last_pose[key]=q
	previous_clip=clip

func rotation_vector(q):
	q=q.normalized()
	if q.w<0: q=-q
	var vector=Vector3(q.x,q.y,q.z)
	return vector.normalized()*2.*atan2(vector.length(),q.w)

func _process_modification():
	var r=get_skeleton()
	if not r or not actor.player or not actor.player.is_playing(): return
	var clip=actor.player.current_animation
	var wrists=[]
	for side in [".R",".L"]:
		var elbow=r.get_bone_global_pose(ids["Elbow"+side])
		wrists.append(elbow.affine_inverse()*r.get_bone_global_pose(ids["Hand"+side]))
	inertialize(r,clip,clampf(get_process_delta_time(),.001,.05))
	var roaming=clip in actor.FREE_LOOPS
	var phase=actor.player.current_animation_position/maxf(.001,actor.player.current_animation_length)
	var dip=.105*crouch+.115*landing_strength*sin(PI*recovery)+.07*settling
	var feet=[]
	for side in [".R",".L"]: feet.append(r.get_bone_global_pose(ids["Foot"+side]).origin)
	if roaming:
		for key in ["Hips","Weapon"]:
			var p=r.get_bone_global_pose(ids[key])
			p.origin.y+=pelvis-dip
			r.set_bone_global_pose(ids[key],p)
		var inertia=(r.global_basis.inverse()*velocity-lag).limit_length(5.)
		var scale_motion=.35 if actor.relaxed_camera else 1.
		var balance=r.global_basis.inverse()*(velocity.slide(Vector3.UP)-momentum).limit_length(5.)
		rotate_joint(r,"Chest",Vector3.UP,(-actor.bank*.85+.24*glance)*scale_motion)
		rotate_joint(r,"Spine",Vector3.BACK,-balance.x*.018*scale_motion)
		rotate_joint(r,"Spine",Vector3.RIGHT,(inertia.z*.022-dip-tuck*.15)*scale_motion)
		rotate_joint(r,"Silk",Vector3.RIGHT,-lag.z*.026*scale_motion)
		rotate_joint(r,"Hair",Vector3.RIGHT,-inertia.z*.035*scale_motion)
		# Lead into a turn with the eyes and spread the arms to balance a jump.
		rotate_joint(r,"Neck",Vector3.UP,(actor.bank*1.36+.63*glance)*scale_motion)
		rotate_joint(r,"Head",Vector3.RIGHT,(-.019*lag.y+.55*dip)*scale_motion)
		for i in 2:
			var side=[".R",".L"][i]
			var sign_side=1. if i==0 else -1.
			rotate_joint(r,"Arm"+side,Vector3.BACK,sign_side*(.4*tuck+.61*dip))
			rotate_joint(r,"Arm"+side,Vector3.RIGHT,sign_side*(.36*tuck-.2*crouch))
			rotate_joint(r,"Elbow"+side,Vector3.RIGHT,.26*tuck)
	for i in LINKS.size():
		if absf(angles[i])>.0001: rotate_joint(r,LINKS[i],Vector3.RIGHT,angles[i])
	for i in 2:
		var side=[".R",".L"][i]
		var foot="Foot"+side
		var point=feet[i]
		var stance={"RoamIdle":1.,"RoamWalk":.53,"RoamJog":.21,"RoamSprint":.15}.get(clip,0.)
		var u=fposmod(phase+.5*i,1.)
		var world=r.global_transform*point
		var was_locked=locked[i]
		if not contact[i] or u>=stance or tuck>.08:
			locked[i]=false
		elif not locked[i]:
			anchors[i]=world
			locked[i]=true
		if locked[i]:
			var offset=(anchors[i]-world).slide(Vector3.UP)
			if offset.length()>.24: locked[i]=false
			else: point+=r.global_basis.inverse()*offset
		if was_locked and not locked[i]:
			release[i]=(anchors[i]-world).slide(Vector3.UP).limit_length(.18)
		if not locked[i] and roaming:
			# Preserve the world anchor through toe-off and damp its correction
			# during swing. A hard unlock can pop the shoe on sharp turns.
			release[i]*=exp(-30.*minf(.05,get_process_delta_time()))
			point+=r.global_basis.inverse()*release[i]
		else:
			release[i]=Vector3.ZERO
		if not locked[i] and roaming and stance<1.:
			var swing=clampf((u-stance)/(1.-stance),0.,1.)
			var nominal={"RoamWalk":1.6,"RoamJog":5.,"RoamSprint":9.}.get(clip,0.)
			var error=velocity.slide(Vector3.UP).length()-nominal*actor.player.get_playing_speed()
			point.z+=clampf(error*.055,-.09,.09)*sin(TAU*swing)
		if roaming:
			# Unfold before landing while keeping the trailing knee bent.
			var extend=smoothstep(1.,5.7,-velocity.y) if body else 0.
			var fold=tuck*(1.-extend*(.93 if i==0 else .68))
			point+=Vector3(0,.21 if i==0 else .12,-.19 if i==0 else .18)*fold
		if (body and (roaming or clip in actor.LOOPS)) or (roaming and tuck>.001):
			var weight=1.-smoothstep(.12,.28,point.y)
			var bank_height=(r.global_basis*point).y-point.y
			point.y+=(ground[i]-bank_height)*weight
			solve(r,"Leg"+side,"Knee"+side,foot,point)
			var normal=(r.global_basis.orthonormalized().inverse()*slopes[i]).normalized()
			var pose=r.get_bone_global_pose(ids[foot])
			pose.basis=Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,normal),weight))*pose.basis
			r.set_bone_global_pose(ids[foot],pose)
		if roaming:
			# Imported wrists are children of the weapon. Keep them attached
			# to the forearm after all spring and balance offsets have run.
			r.set_bone_global_pose(ids["Hand"+side],r.get_bone_global_pose(ids["Elbow"+side])*wrists[i])
		elif not String(clip).begins_with("Roam"):
			solve(r,"Arm"+side,"Elbow"+side,"Hand"+side,r.get_bone_global_pose(ids["Hand"+side]).origin)
