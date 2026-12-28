extends Node3D

const Manager = preload("res://combat/combat_manager.gd")
var manager
var hero
var boss
var encounter := 0
var feedback
var quiet := false
var selected := 0
var yaw := 0.0
var pitch := 0.29
var camera := Camera3D.new()
var hud := Label.new()
var form := ""
var result := ""
var lines := ImmediateMesh.new()
var ink := StandardMaterial3D.new()

func asset(path):
	var doc = GLTFDocument.new()
	var data = GLTFState.new()
	assert(FileAccess.file_exists(path))
	var status = doc.append_from_file(path,data)
	assert(status == OK)
	return doc.generate_scene(data)

func model(pos,color):
	var body = Node3D.new()
	manager.add_child(body)
	body.position = pos
	var pivot = Node3D.new()
	body.add_child(pivot)
	var actor = asset("res://wanderer.glb")
	pivot.add_child(actor)
	for piece in actor.find_children("*","MeshInstance3D",true,false):
		for i in piece.mesh.get_surface_count():
			var mat = piece.mesh.surface_get_material(i)
			if mat.resource_name in ["1a2542","121726","172141"]:
				var tint = mat.duplicate()
				tint.albedo_color = Color(color).darkened(0.58)
				piece.set_surface_override_material(i,tint)
	var blade = asset("res://blade.glb")
	pivot.add_child(blade)
	blade.position = Vector3(0.56,1.11,-0.52)
	blade.rotation.x = -0.95
	return body

func forest():
	# Borrow only the existing stage-zero scenery builder. Never start the campaign.
	var source = preload("res://world.gd").new()
	var landscape = Node3D.new()
	add_child(landscape)
	source.landscape(landscape,0)
	source.batch(landscape)
	source.cam.free()
	source.ui.free()
	source.free()
	var sky = Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("fee4ca")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("b7c7e8")
	sky.ambient_light_energy = 0.56
	sky.fog_enabled = true
	sky.fog_light_color = Color("efcfb6")
	sky.fog_density = 0.018
	camera.environment = sky

func _ready():
	add_child(camera)
	var light = DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-32,135,0)
	light.light_color = Color("ffdbad")
	light.shadow_enabled = true
	light.light_energy = 0.96
	camera.fov = 53
	forest()
	var overlay = MeshInstance3D.new()
	overlay.mesh = lines
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	add_child(overlay)
	add_child(hud)
	hud.position = Vector2(24,18)
	hud.add_theme_font_size_override("font_size",19)
	hud.add_theme_constant_override("outline_size",5)
	if not has_meta("automated"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	reset()

func reset():
	if is_instance_valid(manager): manager.free()
	manager = Manager.new()
	add_child(manager)
	result = ""
	form = ""
	yaw = 0
	manager.boss_phase_changed.connect(func(_a,_p,name): form = name)
	manager.died.connect(func(a):
		a.body.hide()
		if a == hero: result = "DEFEAT")
	manager.victory.connect(func(_a): result = "VICTORY")
	hero = manager.attach(model(Vector3.BACK*4,"36d3df"),Manager.Elements.NAMES.keys()[selected])
	if encounter == 8:
		for x in [-2,2]:
			boss = manager.enemy(model(Vector3(x,0,-2),"e07b48"),"Scout",[Vector3(x,0,1),Vector3(x,0,-4)])
	else:
		var id = Manager.Tactics.BOOK.keys()[encounter]
		boss = manager.enemy(model(Vector3.FORWARD*2,"df4968"),id,[],1.0,240 + 20*encounter)
	feedback = preload("res://combat/feedback.gd").new()
	manager.add_child(feedback)
	feedback.bind(manager)
	feedback.reduced_motion = quiet
	for a in manager.fighters:
		var pivot = a.body.get_child(0)
		feedback.register(a,pivot,null,pivot.get_child(1))
	manager.switch_target(hero)

func movement():
	return Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,
		float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized().rotated(Vector3.UP,yaw)

func _input(event):
	if event is InputEventMouseMotion:
		if hero.target == null: yaw -= event.relative.x * 0.004
		pitch = clampf(pitch + event.relative.y * 0.003,0.15,1.1)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT: manager.act(hero,"light")
		if event.button_index == MOUSE_BUTTON_RIGHT: manager.act(hero,"heavy")
	if not event is InputEventKey or event.echo: return
	if event.keycode == KEY_F: manager.act(hero,"block" if event.pressed else "release")
	if not event.pressed: return
	match event.keycode:
		KEY_ESCAPE: get_tree().quit()
		KEY_SPACE: manager.act(hero,"dodge",movement())
		KEY_C: manager.act(hero,"counter")
		KEY_Q: manager.act(hero,"skill")
		KEY_R: manager.act(hero,"ultimate")
		KEY_TAB: manager.switch_target(hero)
		KEY_L: manager.switch_target(hero,0 if hero.target != null else 1)
		KEY_M:
			quiet = not quiet
			feedback.reduced_motion = quiet
		KEY_ENTER: reset()
		KEY_B:
			encounter = (encounter+1)%9
			reset()
		_:
			if event.keycode >= KEY_1 and event.keycode <= KEY_8:
				selected = event.keycode - KEY_1
				reset()

func ring(center,radius,color):
	lines.surface_set_color(color)
	for i in 48:
		for j in [i,i+1]:
			lines.surface_add_vertex(center + Vector3.UP*0.05 + Vector3.RIGHT.rotated(Vector3.UP,TAU*j/48)*radius)

func _physics_process(dt):
	if manager.finished: return
	var dir = movement()
	if hero.target != null:
		var d = hero.body.position - hero.target.body.position
		if d.length() > 0.25: yaw = atan2(d.x,d.z)
	elif hero.move == "" and dir != Vector3.ZERO:
		hero.face(hero.body.position + dir)
	if hero.stun <= 0 and hero.roll <= 0:
		hero.translate_by(dir * dt * (2 if hero.guard or hero.move != "" else 5))

func _process(_dt):
	var focus = hero.body.position + Vector3.UP
	camera.position = focus + Vector3.RIGHT.rotated(Vector3.UP,yaw)*2.25 + Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*3.25
	camera.look_at(focus + Vector3.FORWARD.rotated(Vector3.UP,yaw)*0.85)
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_LINES,ink)
	ring(hero.body.position,0.49,Color.CYAN)
	if hero.move in ["light","heavy","counter"]:
		var reach = 2.6 if hero.move == "heavy" else 2.1
		var tint = Color.GOLD if hero.age < hero.startup else Color.CYAN
		if hero.age < hero.startup + 0.1:
			for i in range(1,8):
				ring(hero.body.position + hero.forward()*reach*i/7,0.32,tint)
	elif hero.move in ["skill","ultimate"]:
		ring(hero.body.position,9 if hero.move == "ultimate" else 5,Color.CYAN)
	var warnings = ""
	for a in manager.fighters:
		if a.hp <= 0: continue
		if a == hero.target: ring(a.body.position,0.62,Color.GOLD)
		if a.move != "" and a.hostile and a.age < a.startup + 0.1:
			warnings += "   %s %.2f" % [a.move,maxf(0,a.startup-a.age)]
			for zone in a.zones:
				ring(zone.center,zone.outer,Color.ORANGE_RED)
				if zone.inner > 0: ring(zone.center,zone.inner,Color.ORANGE_RED)
				ring(zone.center,lerpf(zone.inner,zone.outer,clampf(a.age/a.startup,0,1)),Color.GOLD)
	lines.surface_end()
	var enemy = hero.target if hero.target != null else boss
	var status = "Parry! C to counter" if hero.counter > 0 else ("Guard" if hero.guard else hero.move)
	hud.text = "FOREST OF LOST SOULS   /   %s   HP %d   Stamina %d   Posture %d   Ultimate %d   %s\n" % [hero.id,hero.hp,hero.stamina,hero.posture,hero.charge,status]
	hud.text += "%s   %s   HP %d   %s\n" % [enemy.id,form,enemy.hp,warnings]
	hud.text += "WASD move    Mouse L/R attack    F guard    C counter    Space dodge    Q skill    R ultimate\n"
	hud.text += "L lock    Tab cycle    1–8 hero    B next encounter    Enter retry    M motion    Esc exit\n" + result
