extends Node3D

signal camera_impact(strength: float, event: Dictionary)
signal clip_phase(actor, action, phase, progress)

@export var reduced_motion := false
@export_range(0.0,0.1) var stop_min := 0.035
@export_range(0.0,0.1) var stop_max := 0.065
const AURAS = ["65edff","53f7ce","ff602c","acf2ae","a6caff","ffaf59","ff89ae","ffe795"]
var graphics
var views := {}
const MAX_SPARKS = 48
const MAX_POINTS = 36
const FADE = .25
const WINDOWS = {"Cut1":Vector2(0.25,0.73),"Cut2":Vector2(0.20,0.75),"Cut3":Vector2(0.31,0.79)}
var sparks := []
var spare := []
var drawing := false
var geometry := ImmediateMesh.new()
var ink := StandardMaterial3D.new()
var manager

func bind(combat, gfx = null):
	if manager == combat: return
	assert(manager == null)
	manager = combat
	for i in MAX_SPARKS:
		spare.append({"p":Vector3.ZERO,"v":Vector3.ZERO,"life":0.0,"tint":Color.WHITE})
	manager.died.connect(_death)
	manager.victory.connect(_finish)
	graphics = gfx
	manager.contact_confirmed.connect(_impact)
	manager.animation_requested.connect(_request)
	var mesh = MeshInstance3D.new()
	mesh.mesh = geometry
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED

func _death(actor):
	if actor.hostile: unregister(actor)
	else: _finish(actor)

func _finish(_actor):
	for a in views.keys(): unregister(a)

func register(actor, pivot: Node3D, animator = null, blade = null):
	assert(pivot != actor.body and actor.body.is_ancestor_of(pivot))
	if views.has(actor): unregister(actor)
	var points = []
	for i in MAX_POINTS:
		points.append({"end":Vector3.ZERO,"grip":Vector3.ZERO,"life":0.0})
	views[actor] = {"pivot":pivot,"rest":pivot.transform,"anim":animator,"blade":blade,
		"base":blade.transform if blade else Transform3D.IDENTITY,"trail":[],"points":points,"cut":1,
		"clip":"","action":"","hold":0.0,"kick":Vector3.ZERO,"life":0.0,"phase":"","speed":null}

func _freeze(v):
	if is_instance_valid(v.anim) and v.speed == null:
		v.speed = v.anim.player.speed_scale
		v.anim.player.speed_scale = 0.0

func _thaw(v):
	if is_instance_valid(v.anim) and v.speed != null:
		v.anim.player.speed_scale = v.speed
	v.speed = null

func _release(v):
	_thaw(v)
	if is_instance_valid(v.anim) and v.clip != "" and v.anim.player.assigned_animation == v.clip:
		v.anim.player.stop(true)
	v.clip = ""
	v.action = ""
	if is_instance_valid(v.blade): v.blade.transform = v.base
	v.points.append_array(v.trail)
	v.trail.clear()

func unregister(actor):
	if not views.has(actor): return
	var v = views[actor]
	_release(v)
	if is_instance_valid(v.pivot): v.pivot.transform = v.rest
	if is_instance_valid(v.blade): v.blade.transform = v.base
	views.erase(actor)

func _exit_tree():
	for a in views.keys(): unregister(a)

func _request(a, action):
	if not views.has(a): return
	var v = views[a]
	_release(v)
	if a.move == "" or a.move != action:
		return
	v.action = action
	v.phase = ""
	v.cut = 3 if action == "heavy" or a.hostile else (2 if action == "counter" else clampi(a.chain,1,3))
	var forest = is_instance_valid(v.anim) and v.anim.has_method("socket_world")
	var light = ["Light","Combo","Heavy"][v.cut-1] if forest else "Light"
	var clip = {"light":light,"heavy":"Heavy","counter":"Combo" if forest else "Light","skill":"Cast",
		"ultimate":a.id+"Ultimate"}.get(action,"Heavy")
	# A blend cannot advance while the player clock is held for absolute seeks.
	var started = false
	if forest and v.anim.has_method("perform") and v.anim.player.has_animation("Cut1"):
		started = v.anim.perform("Cut3" if action == "ultimate" else clip,0.0,0.0)
	elif is_instance_valid(v.anim):
		started = v.anim.play(clip)
	if started:
		v.clip = v.anim.player.assigned_animation
		_freeze(v)
		v.anim.player.seek(0,true)
	_sample(a,v)

func _shower(position,normal,count,tint):
	for i in mini(count,spare.size()):
		var s = spare.pop_back()
		var angle = i * 2.39996
		s.p = position
		s.v = Vector3(cos(angle),sin(angle)+0.55,sin(2*angle)) * (1.9+i%5) + normal
		s.life = 0.14+0.012*(i%8)
		s.tint = tint
		sparks.append(s)

func _impact(e):
	camera_impact.emit(0.0 if reduced_motion else e.intensity,e)
	if reduced_motion: return
	for a in [e.attacker,e.target]:
		if not views.has(a): continue
		var v = views[a]
		if a == e.attacker and v.action == a.move and v.action != "" and v.hold <= 0:
			_sample(a,v)
		_freeze(v)
		# A simultaneous block must not shorten a stronger active impact.
		var duration = lerpf(stop_min,stop_max,e.intensity)
		if e.outcome=="parry": duration = .09
		elif e.outcome=="guard_break": duration = .105
		elif e.action=="heavy": duration = .078
		if e.outcome == "block": duration *= 0.72
		v.hold = maxf(v.hold,duration)
		var force = 1.0 if a == e.target else -0.24
		if e.outcome == "parry": force = -1.25 if a == e.attacker else 0.22
		if e.outcome == "block": force = 0.35 if a == e.target else -0.76
		v.kick = a.body.global_basis.inverse() * e.direction * force * e.intensity
		v.life = 0.18
	if e.outcome in ["parry","block"] and views.has(e.attacker) and views.has(e.target):
		var left = views[e.attacker].anim
		var right = views[e.target].anim
		if is_instance_valid(left) and is_instance_valid(right) and left.has_method("socket_world") and right.has_method("socket_world"):
			var pair = Geometry3D.get_closest_points_between_segments(
				left.socket_world("Weapon").origin,left.socket_world("Tip").origin,
				right.socket_world("Weapon").origin,right.socket_world("Tip").origin)
			if pair[0].distance_to(pair[1])<.24:
				e.position = pair[0].lerp(pair[1],.5)
	if e.outcome == "parry":
		if views.has(e.target) and is_instance_valid(views[e.target].anim):
			var anim = views[e.target].anim
			var played = anim.perform("Parry",0.0,0.0) if anim.has_method("perform") and anim.player.has_animation("Parry") else anim.play("PerfectParry")
			if played:
				anim.player.seek(anim.player.get_animation(anim.player.assigned_animation).length*0.5,true)
		if is_instance_valid(graphics) and graphics.has_method("sparks"):
			graphics.sparks(e.position,e.direction,e.intensity)
			return
		_shower(e.position,-e.direction,19,Color(1,0.83,0.38))
	elif e.outcome in ["block","guard_break"]:
		_shower(e.position,-e.direction,6 if e.outcome == "block" else 13,Color("ffa657"))
	elif e.action == "counter":
		_shower(e.position,e.direction,9,Color("c0f4ff"))
	elif e.action in ["skill","ultimate"] and not is_instance_valid(graphics):
		var element = manager.Elements.NAMES.keys().find(e.attacker.id)
		if element >= 0: _shower(e.position,e.direction,12,Color(AURAS[element]))

func _sample(a,v):
	var t = a.startup if v.phase == "windup" and a.age >= a.startup else a.age
	var phase = "windup" if t < a.startup else ("contact" if t < a.startup+0.1 else "recovery")
	var ratio = 0.5 * t / a.startup if t < a.startup else 0.5 + 0.5 * (t-a.startup)/(a.duration-a.startup)
	# Keep the authored contact at 50 percent and accelerate into it.
	ratio = clampf(ratio,0,1)
	if ratio<.5:
		ratio = .5*pow(2.*ratio,1.45)
	else:
		ratio = 1.-.5*pow(2.-2.*ratio,1.45)
	if v.phase != phase:
		v.phase = phase
		clip_phase.emit(a,a.move,phase,ratio)
	if v.clip != "" and is_instance_valid(v.anim):
		var player = v.anim.player
		if player.assigned_animation == v.clip:
			player.seek(player.get_animation(v.clip).length * ratio,true)
	var side = -1 if v.cut == 2 else 1
	var window = WINDOWS["Cut%d" % v.cut]
	var sweep = clampf(inverse_lerp(window.x,window.y,ratio),0,1)
	if is_instance_valid(v.blade):
		var arc = side * lerpf(-1.1,1.25,smoothstep(0,1,sweep))
		v.blade.transform = v.base
		if v.cut == 3:
			v.blade.rotation = Vector3(-0.22-1.96*sweep,arc*0.28,0)
		else:
			v.blade.rotation = Vector3(-0.9 - 0.9*sweep,arc,0)
	if reduced_motion or a.move in ["skill","ultimate"] or sweep <= 0 or sweep >= 1: return
	var grip = a.body.global_position + Vector3.UP*1.15
	var end = grip + a.forward().rotated(Vector3.UP,side*(sweep-0.5)*2.4)*1.7
	if is_instance_valid(v.blade):
		grip = v.blade.global_position
		end = v.blade.to_global(Vector3.UP*1.36)
	elif is_instance_valid(v.anim) and v.anim.rig:
		var rig = v.anim.rig
		var bone = rig.find_bone("Weapon")
		if bone >= 0:
			var weapon = rig.global_transform * rig.get_bone_global_pose(bone)
			grip = weapon.origin
			end = weapon * Vector3.UP*1.25
			var tip = rig.find_bone("Tip")
			if tip >= 0: end = (rig.global_transform * rig.get_bone_global_pose(tip)).origin
	if not v.trail.is_empty() and v.trail.back().end.is_equal_approx(end): return
	var sample = v.points.pop_back() if not v.points.is_empty() else v.trail.pop_front()
	sample.age = a.age
	sample.basis_at_sample = v.pivot.global_transform
	sample.end = end
	sample.grip = grip
	sample.life = FADE
	v.trail.append(sample)

func _vertex(point, color):
	if not drawing:
		geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
		drawing = true
	geometry.surface_set_color(color)
	geometry.surface_add_vertex(to_local(point))

func _process(dt):
	if not is_instance_valid(manager): return
	geometry.clear_surfaces()
	drawing = false
	for a in views.keys():
		var v = views[a]
		if not is_instance_valid(v.pivot) or not manager.fighters.has(a):
			unregister(a)
			continue
		if v.action != "" and (a.move != v.action or manager.finished):
			_release(v)
		if reduced_motion:
			v.life = 0
			v.hold = 0
			v.points.append_array(v.trail)
			v.trail.clear()
		if v.hold <= 0:
			if v.clip == "": _thaw(v)
			v.life = maxf(0,v.life-dt)
			if v.action != "": _sample(a,v)
		v.hold = maxf(0,v.hold-dt)
		var impulse = v.kick * pow(v.life/0.18,2)
		if a.roll > 0 and not reduced_motion:
			impulse += a.body.global_basis.inverse()*a.direction*sin(PI*a.roll/0.36)*0.85
		v.pivot.transform = v.rest
		v.pivot.position += impulse * 0.105
		if v.hold>0 and not reduced_motion:
			v.pivot.position.x += sin(v.hold*160.)*.013*minf(v.hold*32.,1.)
		v.pivot.rotate_x(impulse.z*0.22)
		v.pivot.rotate_z(-impulse.x*0.22)
		# Recoil is visual. Move only the newest tip with this pose, leaving history in world space.
		if not v.trail.is_empty() and v.trail.back().age == a.age:
			var newest = v.trail.back()
			var delta = v.pivot.global_transform * newest.basis_at_sample.affine_inverse()
			newest.end = delta * newest.end
			newest.grip = delta * newest.grip
			newest.basis_at_sample = v.pivot.global_transform
		if v.hold <= 0:
			for point in v.trail: point.life -= dt
		while not v.trail.is_empty() and v.trail[0].life <= 0: v.points.append(v.trail.pop_front())
		for i in range(1,v.trail.size()):
			var p = v.trail[i-1]
			var q = v.trail[i]
			if p.end.distance_squared_to(q.end)>6.25: continue
			var fade = smoothstep(0.,FADE,q.life)
			var color = Color("45aaff") if not a.hostile else Color("ff8b52")
			if v.action=="counter": color = Color("65efff")
			var outer = Color(1.,1.,1.,fade)
			var inner = Color(color,.76*fade)
			var width = .50*sqrt(fade)
			var lip_p = p.end.lerp(p.grip,width*.14)
			var lip_q = q.end.lerp(q.grip,width*.14)
			_strip(p.end,q.end,lip_p,lip_q,outer,inner)
			_strip(lip_p,lip_q,p.end.lerp(p.grip,width),q.end.lerp(q.grip,width),inner,Color(color,0.))
	var camera = get_viewport().get_camera_3d()
	var axis = camera.global_basis.z if camera else Vector3.BACK
	for i in range(sparks.size()-1,-1,-1):
		var s = sparks[i]
		s.life -= dt
		if s.life <= 0 or reduced_motion:
			spare.append(s)
			sparks.remove_at(i)
			continue
		s.v.y -= 16*dt
		s.p += s.v*dt
		var cross = s.v.cross(axis).normalized()*0.023
		_vertex(s.p+cross,s.tint)
		_vertex(s.p-cross,s.tint)
		_vertex(s.p-s.v*0.055,Color(s.tint,0.05))
	if drawing: geometry.surface_end()


func _strip(a,b,c,d,outer,inner):
	_vertex(a,outer)
	_vertex(b,outer)
	_vertex(d,inner)
	_vertex(a,outer)
	_vertex(d,inner)
	_vertex(c,inner)
