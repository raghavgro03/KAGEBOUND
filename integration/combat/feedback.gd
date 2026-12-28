extends Node3D

signal camera_impact(strength: float, event: Dictionary)
signal clip_phase(actor, action, phase, progress)

@export var reduced_motion := false
@export_range(0.0,0.1) var stop_min := 0.035
@export_range(0.0,0.1) var stop_max := 0.065
const AURAS = ["65edff","53f7ce","ff602c","acf2ae","a6caff","ffaf59","ff89ae","ffe795"]
var graphics
var views := {}
var sparks := []
var geometry := ImmediateMesh.new()
var ink := StandardMaterial3D.new()
var manager

func bind(combat, gfx = null):
	manager = combat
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

func register(actor, pivot: Node3D, animator = null, blade = null):
	assert(pivot != actor.body and actor.body.is_ancestor_of(pivot))
	if views.has(actor): unregister(actor)
	views[actor] = {"pivot":pivot,"rest":pivot.transform,"anim":animator,"blade":blade,
		"base":blade.transform if blade else Transform3D.IDENTITY,"trail":[],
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
	var cut = ["Light","Combo","Heavy"][clampi(a.chain-1,0,2)]
	var clip = {"light":cut,"heavy":"Heavy","counter":"Combo","skill":"Cast",
		"ultimate":a.id+"Ultimate"}.get(action,"Heavy")
	if is_instance_valid(v.anim) and v.anim.play(clip):
		v.clip = v.anim.player.assigned_animation
		_freeze(v)
		v.anim.player.seek(0,true)
	_sample(a,v)

func _impact(e):
	camera_impact.emit(0.0 if reduced_motion else e.intensity,e)
	if reduced_motion: return
	for a in [e.attacker,e.target]:
		if not views.has(a): continue
		var v = views[a]
		if a == e.attacker and v.action == a.move and v.action != "" and v.hold <= 0:
			_sample(a,v)
		_freeze(v)
		v.hold = maxf(v.hold,lerpf(stop_min,stop_max,e.intensity))
		var force = 1.0 if a == e.target else -0.24
		if e.outcome == "parry": force = -1.25 if a == e.attacker else 0.22
		v.kick = a.body.global_basis.inverse() * e.direction * force * e.intensity
		v.life = 0.18
	if e.outcome == "parry":
		if views.has(e.target) and is_instance_valid(views[e.target].anim):
			var anim = views[e.target].anim
			if anim.play("PerfectParry"):
				anim.player.seek(anim.player.get_animation(anim.player.assigned_animation).length*0.5,true)
		if is_instance_valid(graphics) and graphics.has_method("sparks"):
			graphics.sparks(e.position,e.direction,e.intensity)
			return
		for i in 19:
			var angle = i * 2.39996
			var velocity = Vector3(cos(angle),sin(angle)+0.55,sin(2*angle)) * (1.9 + i%5)
			sparks.append({"p":e.position,"v":velocity,"life":0.14+0.012*(i%8)})
	elif e.action in ["skill","ultimate"] and not is_instance_valid(graphics):
		# Journey already emits its elemental burst on the cast cue.
		var element = manager.Elements.NAMES.keys().find(e.attacker.id)
		if element>=0:
			for i in 12:
				var velocity = Vector3(3,1+i%3,0).rotated(Vector3.UP,TAU*i/12)
				sparks.append({"p":e.position,"v":velocity,"life":0.19,"tint":Color(AURAS[element])})

func _sample(a,v):
	var t = a.startup if v.phase == "windup" and a.age >= a.startup else a.age
	var phase = "windup" if t < a.startup else ("contact" if t < a.startup+0.1 else "recovery")
	var ratio = 0.5 * t / a.startup if t < a.startup else 0.5 + 0.5 * (t-a.startup)/(a.duration-a.startup)
	if v.phase != phase:
		v.phase = phase
		clip_phase.emit(a,a.move,phase,ratio)
	if v.clip != "" and is_instance_valid(v.anim):
		var player = v.anim.player
		if player.assigned_animation == v.clip:
			player.seek(player.get_animation(v.clip).length * ratio,true)
	var side = -1 if a.chain == 2 else 1
	var sweep = clampf((t-a.startup+0.075)/0.18,0,1)
	if is_instance_valid(v.blade):
		var arc = side * lerpf(-1.1,1.25,smoothstep(0,1,sweep))
		v.blade.transform = v.base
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
			if tip>=0: end = (rig.global_transform * rig.get_bone_global_pose(tip)).origin
	v.trail.append({"end":end,"grip":grip,"life":0.085})

func _process(dt):
	if not is_instance_valid(manager): return
	var vertices = []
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
			v.trail.clear()
		if v.hold <= 0:
			if v.clip == "": _thaw(v)
			v.life = maxf(0,v.life-dt)
			if v.action != "": _sample(a,v)
		v.hold = maxf(0,v.hold-dt)
		var impulse = v.kick * pow(v.life/0.18,2)
		v.pivot.transform = v.rest
		v.pivot.position += impulse * 0.105
		v.pivot.rotate_x(impulse.z*0.22)
		v.pivot.rotate_z(-impulse.x*0.22)
		if v.hold <= 0:
			for point in v.trail: point.life -= dt
		while not v.trail.is_empty() and v.trail[0].life <= 0: v.trail.pop_front()
		for i in range(1,v.trail.size()):
			var p = v.trail[i-1]
			var q = v.trail[i]
			var near_p = p.end.lerp(p.grip,p.life*3.5)
			var near_q = q.end.lerp(q.grip,q.life*3.5)
			var color = Color(0.48,0.83,1,q.life*11)
			for point in [p.end,q.end,near_q,p.end,near_q,near_p]:
				vertices.append([point,color])
	if reduced_motion: sparks.clear()
	for s in sparks.duplicate():
		s.life -= dt
		if s.life <= 0:
			sparks.erase(s)
			continue
		s.v.y -= 16*dt
		s.p += s.v*dt
		var camera = get_viewport().get_camera_3d()
		var axis = camera.global_basis.z if camera else Vector3.BACK
		var cross = s.v.cross(axis).normalized()*0.023
		vertices.append([s.p+cross,s.get("tint",Color(1,0.87,0.42))])
		vertices.append([s.p-cross,s.get("tint",Color(1,0.7,0.2))])
		vertices.append([s.p-s.v*0.055,Color(s.get("tint",Color(1,0.16,0)),0.05)])
	geometry.clear_surfaces()
	if vertices.is_empty(): return
	geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	for vertex in vertices:
		geometry.surface_set_color(vertex[1])
		geometry.surface_add_vertex(to_local(vertex[0]))
	geometry.surface_end()
