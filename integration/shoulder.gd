extends RefCounted

# Presentation only. Never write to the gameplay heading or lock target.
var height_m := 1.80
var running := false
var surge := 0.
var pull := 0.

func dash():
	if not reduced: surge=1.

var sensitivity = .0026
var reduced = false
var tracking = false
var turn = 0.0
var tilt = .21
var length_m = 3.0
var kick = 0.0
var phase = 0.0
var initialized = false
var probe = SphereShape3D.new()

func _init():
	probe.radius = .19

func setting(event):
	if not event is InputEventKey or not event.pressed or event.echo:
		return ""
	match event.keycode:
		KEY_F6:
			reduced = not reduced
			kick = 0
			return "Reduced motion "+("on" if reduced else "off")
		KEY_F7:
			tracking = not tracking
			return "Camera focus "+("on" if tracking else "off")
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			sensitivity = clampf(sensitivity+(.0003 if event.keycode==KEY_BRACKETRIGHT else -.0003),.0005,.006)
			return "Look sensitivity %d%%"%roundi(100*sensitivity/.0026)
	return ""

func impact(strength = 1.0):
	if not reduced:
		kick = maxf(kick,clampf(strength,0,1))
		phase = 0.0

func follow(camera:Camera3D, actor:Node3D, yaw:float, pitch:float, zoom:float, dt:float, road:bool, threat:Node3D=null):
	surge = move_toward(surge,0.,dt*3.6)
	pull = lerpf(pull,0. if reduced else ((.35 if running else 0.)+.18*sin(PI*surge)),1-exp(-10*dt))
	zoom+=pull
	var anchor = actor.global_position+Vector3.UP*(height_m-.25)
	var heading = yaw
	if threat and tracking:
		var diff = actor.global_position-threat.global_position
		if diff.length_squared()>.01:
			heading = atan2(diff.x,diff.z)
	var blend = 1.0 if not initialized else 1-exp(-19*dt)
	turn = lerp_angle(turn,heading,blend)
	tilt = lerpf(tilt,maxf(.27,pitch) if threat else maxf(.025,pitch-.095),blend)
	var back = Vector3.BACK.rotated(Vector3.UP,turn)
	var right = Vector3.RIGHT.rotated(Vector3.UP,turn)
	var side = right*(1.36 if threat else .84)
	var arm = (back*cos(tilt)+Vector3.UP*sin(tilt))*(zoom+(.38 if threat else 0.0))+side
	if road:
		# Batched campaign scenery has no physics. Slide along the clear road.
		arm.x = clampf(arm.x,-4.27-anchor.x,4.27-anchor.x)
		if arm.length()<2.65:
			arm.y = sqrt(2.65**2-arm.x**2-arm.z**2)
		length_m = arm.length()
	else:
		# Sweep the whole shoulder offset too, including the near-plane clearance.
		var query = PhysicsShapeQueryParameters3D.new()
		query.shape = probe
		query.transform = Transform3D(Basis.IDENTITY,anchor)
		query.motion = arm
		query.exclude = [actor.get_rid()]
		var space = actor.get_world_3d().direct_space_state
		var safe = space.cast_motion(query)[0]*arm.length()
		query.motion = Vector3.ZERO
		if not space.intersect_shape(query,1).is_empty():
			safe = 0
		length_m = minf(safe,lerpf(length_m,arm.length(),1-exp(-9*dt))) if initialized else safe
		arm = arm.normalized()*length_m
	var aim = anchor+side*(.5 if threat else .83)-back*.65-Vector3.UP*(.52 if threat else .39)
	if threat:
		aim += (threat.global_position-actor.global_position).limit_length(3)*.12
	phase += dt
	aim += (right*sin(phase*91)+Vector3.UP*cos(phase*68))*.042*kick
	kick *= exp(-17*dt)
	camera.global_position = anchor+arm
	if length_m<.8:
		aim = anchor-back*2-Vector3.UP*.35
	camera.look_at(aim,Vector3.UP)
	camera.fov = lerpf(camera.fov,(65 if threat else 59)+pull*8.,blend)
	initialized = true
