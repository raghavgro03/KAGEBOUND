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
			impact(1.6)
		airborne=false
		floor_time=.095
	else:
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
	velocity=(pos-previous)/dt
	previous=pos
	var local=r.global_basis.inverse()*velocity
	lag=lag.lerp(local,1.-exp(-9.*dt))
	recovery=maxf(0.,recovery-dt*4.5)
	tuck=lerpf(tuck,1. if airborne else 0.,1.-exp(-16.*dt))
	crouch=lerpf(crouch,1. if windup>0 else 0.,1.-exp(-30.*dt))
	for i in 2:
		var shoe=r.global_transform*r.get_bone_global_pose(ids["Foot"+[".R",".L"][i]]).origin
		if locked[i]: shoe=anchors[i]
		shoe.y=pos.y
		var ray=PhysicsRayQueryParameters3D.create(shoe+Vector3.UP*.32,shoe-Vector3.UP*.38)
		ray.exclude=[body.get_rid()]
		var hit=body.get_world_3d().direct_space_state.intersect_ray(ray)
		contact[i]=not airborne and not hit.is_empty() and hit.normal.y>.7 and absf(hit.position.y-pos.y)<.24
		ground[i]=lerpf(ground[i],hit.position.y-pos.y if contact[i] else 0.,1.-exp(-29.*dt))
		slopes[i]=slopes[i].lerp(hit.normal if contact[i] else Vector3.UP,1.-exp(-24.*dt)).normalized()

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
	var dip=.105*crouch+.115*sin(PI*recovery)
	var feet=[]
	for side in [".R",".L"]: feet.append(r.get_bone_global_pose(ids["Foot"+side]).origin)
	if roaming:
		for key in ["Hips","Weapon"]:
			var p=r.get_bone_global_pose(ids[key])
			p.origin.y-=dip
			r.set_bone_global_pose(ids[key],p)
		var inertia=(r.global_basis.inverse()*velocity-lag).limit_length(5.)
		var scale_motion=.35 if actor.relaxed_camera else 1.
		rotate_joint(r,"Chest",Vector3.UP,-actor.bank*.85)
		rotate_joint(r,"Spine",Vector3.RIGHT,(inertia.z*.022-dip-tuck*.15)*scale_motion)
		rotate_joint(r,"Silk",Vector3.RIGHT,-lag.z*.026*scale_motion)
		rotate_joint(r,"Hair",Vector3.RIGHT,-inertia.z*.035*scale_motion)
		# Lead into a turn with the eyes and spread the arms to balance a jump.
		rotate_joint(r,"Neck",Vector3.UP,actor.bank*1.36*scale_motion)
		rotate_joint(r,"Head",Vector3.RIGHT,(-.019*lag.y+.55*dip)*scale_motion)
		for i in 2:
			var side=[".R",".L"][i]
			var sign_side=1. if i==0 else -1.
			rotate_joint(r,"Arm"+side,Vector3.BACK,sign_side*(.4*tuck+.61*dip))
			rotate_joint(r,"Arm"+side,Vector3.RIGHT,sign_side*(.36*tuck-.2*crouch))
			rotate_joint(r,"Elbow"+side,Vector3.RIGHT,.26*tuck)
			# Roaming hands are still parented to Weapon in the imported rig.
			r.set_bone_global_pose(ids["Hand"+side],r.get_bone_global_pose(ids["Elbow"+side])*wrists[i])
	for i in LINKS.size():
		if absf(angles[i])>.0001: rotate_joint(r,LINKS[i],Vector3.RIGHT,angles[i])
	for i in 2:
		var side=[".R",".L"][i]
		var foot="Foot"+side
		var point=feet[i]
		var stance={"RoamIdle":1.,"RoamWalk":.53,"RoamJog":.21,"RoamSprint":.15}.get(clip,0.)
		var u=fposmod(phase+.5*i,1.)
		var world=r.global_transform*point
		if not contact[i] or u>=stance or tuck>.08:
			locked[i]=false
		elif not locked[i]:
			anchors[i]=world
			locked[i]=true
		if locked[i]:
			var offset=(anchors[i]-world).slide(Vector3.UP)
			if offset.length()>.24: locked[i]=false
			else: point+=r.global_basis.inverse()*offset
		elif roaming and stance<1.:
			var swing=clampf((u-stance)/(1.-stance),0.,1.)
			var nominal={"RoamWalk":1.6,"RoamJog":5.,"RoamSprint":9.}.get(clip,0.)
			var error=velocity.slide(Vector3.UP).length()-nominal*actor.player.get_playing_speed()
			point.z+=clampf(error*.055,-.09,.09)*sin(TAU*swing)
		if roaming:
			point+=Vector3(0,.21 if i==0 else .12,-.19 if i==0 else .18)*tuck
		if body and (roaming or clip in actor.LOOPS):
			var weight=1.-smoothstep(.12,.28,point.y)
			point.y+=ground[i]*weight
			solve(r,"Leg"+side,"Knee"+side,foot,point)
			var normal=(r.global_basis.orthonormalized().inverse()*slopes[i]).normalized()
			var pose=r.get_bone_global_pose(ids[foot])
			pose.basis=Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,normal),weight))*pose.basis
			r.set_bone_global_pose(ids[foot],pose)
		if not String(clip).begins_with("Roam"):
			solve(r,"Arm"+side,"Elbow"+side,"Hand"+side,r.get_bone_global_pose(ids["Hand"+side]).origin)
