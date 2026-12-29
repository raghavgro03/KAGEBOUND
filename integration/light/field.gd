extends Node3D
## The hosts supply a world position and an optional path. Everything here is visual.
var origin := Vector3.ZERO
var region := 0
var surge := false
var remaining := 0.
var path := PackedVector3Array()
var point := 0
var heading := Vector2.RIGHT
var gust := 0.
var stream := CPUParticles3D.new()
var glints := CPUParticles3D.new()
var mesh := ImmediateMesh.new()
var silk := StandardMaterial3D.new()
var prev_region := -1
var trail := MeshInstance3D.new()
var clock := 0.
var reduced := false

func _ready():
	trail.mesh=mesh
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)
	silk.vertex_color_use_as_albedo=true
	silk.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	silk.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	silk.cull_mode=BaseMaterial3D.CULL_DISABLED
	silk.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	for p in [stream,glints]:
		p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents=Vector3(8,2,8)
		p.gravity=Vector3.ZERO
		p.lifetime=3.
		p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.angular_velocity_min=-165
		p.angular_velocity_max=165
		p.spread=16
		add_child(p)
	glints.mesh=get_parent().mote(Vector3.ONE*.026,Color("ffe38a"),3.)
	glints.direction=Vector3.UP
	glints.initial_velocity_min=.18
	glints.initial_velocity_max=.54
	glints.amount=38

func track(position_world:Vector3,burst:bool,id:int):
	origin=position_world
	region=id
	surge=burst

func guide(route:PackedVector3Array):
	if route.is_empty(): return
	path=route
	point=0
	remaining=4.

func kick(at:Vector3,dir:Vector3):
	var gfx=get_parent()
	if gfx.climate.reduced: return
	var wet = gfx.climate.wet>.33
	var puff=gfx.burst(at+Vector3.UP*.07,gfx.Element.TIDE if wet else gfx.Element.STONE)
	puff.emitting=false
	puff.mesh=gfx.mote(Vector3(.019,.079,.019) if wet else Vector3.ONE*.047,Color("bddced") if wet else Color("967853"),.16)
	puff.initial_velocity_min=1.2
	puff.initial_velocity_max=3.6
	puff.gravity=Vector3.DOWN*9
	puff.direction=(Vector3.UP-dir*.75).normalized()
	puff.spread=48
	puff.lifetime=.42
	puff.restart()
	puff.emitting=true

func leaves():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var maple=region in [0,4,6,8]
	var lobes=7 if maple else 5
	for i in lobes:
		var a=i*TAU/lobes
		var axis=Vector3(cos(a),0,sin(a))
		var side=axis.cross(Vector3.UP)
		var size=.084 if maple else (.023 if region==7 else .042)
		for v in [Vector3.ZERO,axis*.39-side*.22,axis+Vector3.UP*.23,Vector3.ZERO,axis+Vector3.UP*.23,axis*.39+side*.22]:
			st.add_vertex(v*size)
	st.generate_normals()
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=Color(["f1471d","d4a961","9ac544","dcecf9","ff9826","f29cde","ffd145","fa5924","ffbe37"][region])
	mat.emission_enabled=true
	mat.emission=mat.albedo_color
	mat.emission_energy_multiplier=1.7 if region==7 else .19
	st.set_material(mat)
	return st.commit()

func tick(gfx,dt):
	clock+=dt
	remaining=maxf(0,remaining-dt)
	reduced=gfx.climate.reduced
	if remaining>0:
		while point<path.size()-1 and origin.distance_squared_to(path[point])<2.25:
			point+=1
		var delta=path[point]-origin
		heading=Vector2(delta.x,delta.z).normalized()
	else:
		heading=Vector2(1.,.42*sin(clock*.35)).normalized()
	var power=1.95 if remaining>0 else .78+.26*sin(clock*1.78)
	if reduced: power*=.32
	gfx.set_wind(heading,power)
	for mat in [gfx.surfaces.foliage,gfx.surfaces.Silver]:
		mat.set_shader_parameter("walker",origin)
		mat.set_shader_parameter("rush",1. if surge else 0.)
	if prev_region!=region:
		prev_region=region
		stream.mesh=leaves()
	var count = [26,54,90,134][gfx.particle_level]
	if stream.amount!=count: stream.amount=count
	stream.emitting=not reduced
	stream.global_position=origin+Vector3.UP*3.3-Vector3(heading.x,0,heading.y)*3
	glints.global_position=origin+Vector3.UP*1.3
	glints.emitting=not reduced and gfx.climate.night>.35 and region in [0,2,5,8]
	stream.direction=Vector3(heading.x,-.27,heading.y).normalized()
	stream.initial_velocity_min=power*1.9
	stream.initial_velocity_max=power*2.85
	mesh.clear_surfaces()
	if remaining>0:
		draw_wind()

func draw_wind():
	var forward=Vector3(heading.x,0,heading.y)
	var side=forward.cross(Vector3.UP)
	trail.global_position=origin
	var fade=minf(1.,remaining*3.)
	if reduced:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,silk)
		mesh.surface_set_color(Color(1,.85,.52,.94))
		for q in [forward*2.5,forward*1.8-side*.27,forward*1.8+side*.27]:
			mesh.surface_add_vertex(q+Vector3.UP*.23)
		mesh.surface_end()
		return
	for k in 6:
		var phase=fposmod(clock*1.24+k*.367,1.)
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,silk)
		for i in 18:
			var t=i/17.
			var d=phase*9.+2.9*t-1.
			var p=forward*d+side*((k-2.5)*.65+.24*sin(d*1.3+k))+Vector3.UP*(.5+k*.25+.16*sin(k+.9*d))
			mesh.surface_set_color(Color(1.,.91,.62,fade*sin(PI*t)*sin(PI*phase)*.7))
			mesh.surface_add_vertex(p)
			mesh.surface_add_vertex(p+Vector3.UP*.027)
		mesh.surface_end()
