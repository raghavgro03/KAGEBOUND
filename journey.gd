extends "res://integration/cedar/stream.gd"

const Combat = preload("res://integration/combat/contacts.gd")
const Legacy = preload("res://world.gd")
var gfx = preload("res://integration/light/profile.gd").new()
const Phone=preload("res://integration/phone.gd")
var selected=0
var evade_left := 0.
var evade_delay := 0.
var vault: Node3D
var entrance_id := -1
var threshold := Vector3.ZERO
var seal_duel := false
var room
var party=preload("res://world/party.gd").new()
const Depths=preload("res://world/depths.gd")
var confirm_exit := false
var interface_layer
const Hollow=preload("res://world/hollows.gd")
var dash_range := 3.6
var evade_vec := Vector3.ZERO

func travel_dash():
	if champion.dynamics.airborne or champion.dynamics.windup>0: return
	if fight or panel.visible or journal or evade_delay>0 or is_instance_valid(focus):
		return
	evade_vec = direction()
	if evade_vec.is_zero_approx(): evade_vec=-champion.model.global_basis.z.normalized()
	dash_range=3.6
	if not room:
		var hit=KinematicCollision3D.new()
		if player.test_move(player.global_transform,evade_vec*3.6,hit) and hit.get_normal().y<.6:
			dash_range=clampf(hit.get_travel().length()-.025,0.,3.6)
	evade_left=.3
	evade_delay=.42 if "Windstep" in journey.data.skills else .65
	champion.dash(evade_vec,evade_left)
	gfx.field.kick(player.position,evade_vec)
	shoulder.dash()
	play_sound(0)

func travel_velocity(v: Vector3,dt: float):
	if not room: champion.dynamics.jump_step(dt)
	if evade_left<=0:
		if Input.is_key_pressed(KEY_ALT) or (pad.move.length()>.25 and pad.move.length()<.54): return v.limit_length(1.6)
		return v
	var step=minf(dt,evade_left)
	var start=1.-evade_left/.3
	evade_left-=step
	var finish=1.-evade_left/.3
	# Integrate a launch and brake curve, preserving the 3.6 m dash at any FPS.
	var distance=dash_range*((finish-start)-.63*(sin(TAU*finish)-sin(TAU*start))/TAU)
	return evade_vec*distance/dt

func fit_hero():
	shoulder.height_m=champion.height_m
	var shape=player.get_node("CollisionShape3D")
	shape.shape.height=champion.height_m
	shape.position.y=champion.height_m*.5

var guardian
var champion = preload("res://integration/cast/actor.gd").new()
var fight
var feedback
var hero
var enemy
var arena_center: Vector3
var form = ""
var yaw = 0.0
var pitch = .22
var zoom = 3.7
var shoulder = preload("res://integration/shoulder.gd").new()
var marker = ImmediateMesh.new()
var ink = StandardMaterial3D.new()
var testing = "--journey-test" in OS.get_cmdline_user_args()
var capturing = "--journey-capture" in OS.get_cmdline_user_args()
var grace = 0
var sound = AudioStreamPlayer.new()
var samples = []
var muted = false

func _ready():
	terrain_material = gfx.surfaces.terrain
	region_loaded.connect(dress_region)
	super()
	add_child(gfx)
	gfx.bind(camera,find_children("*","DirectionalLight3D",true,false)[0])
	for sky in find_children("*","WorldEnvironment",true,false):
		sky.environment = gfx.env
	gfx.day_seconds = 0
	gfx.golden_hour(8)
	gfx.set_quality(get_tree().get_meta("journey_quality",get_tree().get_meta("road_quality",0 if Phone.enabled() else 2)))
	camera.top_level = true
	camera.fov = 60
	camera.near = .08
	champion.wear_kasa = true
	player.add_child(champion)
	champion.rotation.y = PI
	if not champion.equip("Ren",gfx.quality<2):
		push_error("Ren requires Godot asset import")
		return
	fit_hero()
	champion.set_exploring(true)
	var factory = Legacy.new()
	gfx.ground_contact(player)
	for i in 4: samples.append(factory.make_sound(i))
	factory.free()
	add_child(sound)
	var rings = MeshInstance3D.new()
	rings.mesh = marker
	rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rings)
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	grace = Time.get_ticks_msec()+220
	if testing or capturing:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		call_deferred("verify")
	# Defer the first sweep until the streamed colliders have synchronized.
	camera.global_position = player.global_position + Vector3(.5,2.15,3)
	camera.look_at(player.global_position + Vector3(.4,1,-.65))

	if Phone.enabled(): add_child(Phone.new())
	interface_layer=preload("res://world/satchel.gd").new()
	add_child(interface_layer)
	add_child(party)
	if get_tree().get_meta("resume_realm",false):
		get_tree().set_meta("resume_realm",false)
		load_latest()
	shoulder.initialized=false

func load_latest():
	super()
	if selected!=journey.data.hero: switch_hero(journey.data.hero)
	if fight==null:
		evade_left=0.
		player.velocity=Vector3.ZERO
		shoulder.initialized=false

func switch_hero(index):
	if champion.equip(champion.ROSTER[index],gfx.quality<2):
		fit_hero()
		champion.set_exploring(true)
		selected=index
		journey.data.hero=index
		notify(champion.ROSTER[index]+"   /   "+Combat.Elements.NAMES[champion.ROSTER[index]])

func dress_region(id,tile):
	if tile.has_meta("dressed"): return
	tile.set_meta("dressed",true)
	preload("res://integration/cedar/dress.gd").tile(tile,COLORS[id],gfx.surfaces)
	var positions = []
	for z in [-24,-9,6,18,31]:
		for side in [-1,1]:
			positions.append(Vector3(3.0*side,0,z))
	gfx.climate.dress(tile,positions)
	for node in tile.get_children():
		if node is MeshInstance3D and node.material_override==tile.palette["bba084"]:
			node.material_override=gfx.climate.slate
	preload("res://integration/presentation.gd").dress_npcs(tile)
	for node in tile.get_children():
		if node is MeshInstance3D and node.material_override==tile.palette.get("468a99"):
			var plane=PlaneMesh.new()
			plane.size=Vector2(80,6)
			plane.subdivide_width=64
			plane.subdivide_depth=6
			node.mesh=plane
			node.material_override=gfx.surfaces.water
	var rng=RandomNumberGenerator.new()
	rng.seed=840+id
	for side in [-1,1]:
		var points:Array[Transform3D]=[]
		for i in 280:
			var z=rng.randf_range(-15,26)
			if abs(z)<2.7: continue
			var pos=Vector3(side*rng.randf_range(2.65,5.8),0,z)
			points.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),pos))
		tile.add_child(gfx.grass_patch(points))

func play_sound(index):
	if muted or DisplayServer.get_name()=="headless": return
	sound.stream = samples[index]
	sound.play()

func orbit(dt=1.0/60):
	shoulder.follow(camera,player,yaw,pitch,zoom,dt,false,enemy.body if fight else null)
	champion.visible = shoulder.length_m>.82

var pad = preload("res://integration/pad.gd").new()

func axis(a,b):
	var stick = pad.direction()
	if stick!=Vector2.ZERO:
		return stick.x if a==KEY_D else stick.y
	return super(a,b)

func direction():
	return Vector3(axis(KEY_D,KEY_A),0,axis(KEY_S,KEY_W)).normalized().rotated(Vector3.UP,yaw)

func guide_wind():
	var here=current(player.position)
	var goal=journey.data.stage
	if fight:
		gfx.field.guide(PackedVector3Array([enemy.body.position]))
		return
	var dest=center(goal)+Vector3(0,0,-31 if goal!=8 else 0)
	if here!=goal:
		# Route to the next open crossing of the 3x3 grid, even if the destination is parked.
		var diff=center(goal)-center(here)
		var along=Vector3(signf(diff.x),0,0) if absf(diff.x)>0 else Vector3(0,0,signf(diff.z))
		dest=center(here)+along*39.
	var nav=player.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav)==0:
		notify("The path is loading. Press T again.")
		return
	var path=NavigationServer3D.map_get_path(nav,player.position,dest,true)
	if path.is_empty():
		notify("No open path")
		return
	gfx.field.guide(path)
	notify("Wind • "+NAMES[goal])

func enter_room(point,deep=false):
	room=Depths.new() if deep else preload("res://world/hearth.gd").new()
	add_child(room)
	room.furnish(point.get_meta("region") if deep else point.get_meta("kind")=="hall",point.global_position)
	for tile in loaded.values(): tile.hide()
	gfx.rain.hide()
	gfx.petals.hide()
	gfx.field.hide()
	gfx.field.remaining=0.
	focus=null
	player.position=room.global_position+Vector3(0,.08,.7 if deep else 3.2)
	player.velocity=Vector3.ZERO
	yaw=0
	shoulder.initialized=false
	if deep:
		notify(Hollow.TITLES[room.region]+"   /   Find both seals")
		return
	notify("Dawnkeep   •   Royal hall" if room.palace else "Hana   •   Guesthouse")

func leave_room():
	player.position=room.home
	player.velocity=Vector3.ZERO
	room.queue_free()
	room=null
	for tile in loaded.values(): tile.show()
	gfx.rain.show()
	gfx.petals.show()
	gfx.field.show()
	shoulder.initialized=false
	notify(NAMES[current(player.position)])

func room_step(dt,v):
	timer-=dt
	if journal: return
	var delta=travel_velocity(v*4.,dt)*dt
	if room is Depths:
		player.position=room.global_position+room.move_local(player.position-room.global_position,delta)
		return
	var local=player.position-room.global_position+delta
	player.position=room.global_position+local.clamp(Vector3(-3.26,.08,-3.48),Vector3(3.26,.08,6.6))

func title():
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://realm.tscn")

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and not confirm_exit and not fight:
		if event.keycode==KEY_F8 or (party.panel.visible and event.keycode==KEY_ESCAPE):
			party.toggle()
			get_viewport().set_input_as_handled()
			return
	if party.panel.visible: return
	if event is InputEventJoypadMotion:
		pad.motion(event)
		return
	if event is InputEventJoypadButton:
		event = pad.button(event,false,true)
		if not event: return
	if not player: return
	if confirm_exit:
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE,KEY_ENTER: confirm_exit=false
				KEY_Q: title()
				KEY_S:
					if journey.save_new()!="": title()
					else:
						confirm_exit=false
						notify("Save failed. Still in the world.")
		return
	var notice = shoulder.setting(event)
	if notice:
		if fight: feedback.reduced_motion = shoulder.reduced
		notify(notice)
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_V:
		yaw = player.rotation.y if fight else champion.global_rotation.y-PI
		pitch = .21
		zoom = 3
		shoulder.tracking = false
		return
	if event is InputEventMouseMotion and not testing and not capturing and Time.get_ticks_msec()>grace:
		if not panel.visible and not journal:
			if not fight or not hero.target: yaw -= event.screen_relative.x*shoulder.sensitivity
			pitch = clampf(pitch+event.screen_relative.y*shoulder.sensitivity,.04,.8)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=maxf(2.8,zoom-.45)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(7,zoom+.45)
		if fight and event.button_index in [1,2]:
			fight.act(hero,"light" if event.button_index==1 else "heavy")
	if not event is InputEventKey or event.echo: return
	if fight and event.keycode==KEY_F:
		fight.act(hero,"block" if event.pressed else "release")
	if not event.pressed: return
	match event.keycode:
		KEY_ESCAPE:
			if panel.visible: panel.hide()
			elif journal: journal=false
			elif is_instance_valid(focus): focus=null
			elif fight: end_duel(false)
			elif room: leave_room()
			elif Phone.enabled(): title()
			else: confirm_exit=true
			return
		KEY_T:
			if not panel.visible and not room and not journal: guide_wind()
			return
		KEY_F10:
			notify(gfx.climate.toggle_film(gfx))
			return
		KEY_F2:
			gfx.set_quality((int(gfx.quality)+1)%(2 if Phone.enabled() else 4))
			champion.detail(gfx.quality<2)
			if fight: guardian.detail(gfx.quality<2)
			get_tree().set_meta("journey_quality",int(gfx.quality))
			notify("Graphics   "+["Performance","Balanced","High","Ultra"][gfx.quality])
			return
		KEY_F4:
			notify("Weather   "+gfx.climate.cycle(gfx))
			return
		KEY_F3:
			muted = not muted
			return
	if fight:
		match event.keycode:
			KEY_SPACE: fight.act(hero,"dodge",direction())
			KEY_Q: fight.act(hero,"skill")
			KEY_R: fight.act(hero,"ultimate")
			KEY_C: fight.act(hero,"counter")
			KEY_L: fight.switch_target(hero,0 if hero.target else 1)
		return
	if event.keycode==KEY_X and not room and not journal and not panel.visible and evade_left<=0:
		champion.dynamics.queued=.16
		return
	if event.keycode==KEY_SPACE:
		travel_dash()
		return
	if evade_left<=0: command(event.keycode)

func command(key):
	if fight: return
	if room and key in [KEY_E,KEY_M,KEY_R,KEY_F9]:
		if key==KEY_E and not journal: room.use(self)
		else: notify("Leave the building first.")
		return
	if journal and key>=KEY_1 and key<=KEY_5:
		notify(journey.learn(key-KEY_1))
		return
	if journal and key not in [KEY_J,KEY_F5,KEY_C,KEY_B,KEY_I,KEY_H,KEY_M]: return
	if not panel.visible and key>=KEY_1 and key<=KEY_8 and not is_instance_valid(focus):
		switch_hero(key-KEY_1)
		return
	if key==KEY_G and not room and not panel.visible:
		var gate=nearby()
		if gate and gate.get_meta("kind")=="entrance": enter_room(gate,true)
		else: notify("Press G beside a marked cave or door.")
		return
	if key==KEY_E and not panel.visible:
		var point=nearby()
		if point and point.get_meta("kind") in ["home","hall"]:
			enter_room(point)
			return
		if point and point.get_meta("kind")=="entrance":
			start_duel(point.get_meta("region"),point.global_position)
			return
	super(key)

func start_duel(id,location):
	# Only a present, nearby gate can request combat.
	var gate=nearby()
	if fight or id<0 or id>=8 or not gate or gate.get_meta("kind")!="entrance": return
	if gate.get_meta("region")!=id or not gate.global_position.is_equal_approx(location): return
	entrance_id=id
	threshold=location+Vector3.BACK*2.25
	seal_duel=id==journey.data.stage
	var opponent=BOSSES[id] if seal_duel else ["Ronin","Warden","Sentry"][id%3]
	form="Sanctum guard"
	evade_left=0.
	focus=null
	journal=false
	arena_center=location+Vector3.UP*48.
	vault=Hollow.chamber(self,id,arena_center)
	for tile in loaded.values(): tile.hide()
	gfx.rain.hide()
	gfx.petals.hide()
	gfx.field.hide()
	gfx.field.remaining=0.
	champion.set_exploring(false)
	player.position=arena_center+Vector3(0,.11,3)
	player.velocity=Vector3.ZERO
	player.rotation.y=0
	champion.rotation.y=PI
	shoulder.initialized=false
	yaw=0
	fight=Combat.new()
	add_child(fight)
	fight.set_physics_process(false)
	hero=fight.attach(player,champion.ROSTER[selected])
	hero.hp=journey.data.hp
	hero.sword_scale=1.+(.25 if journey.data.equipped else 0.)+(.20 if "Steel hand" in journey.data.skills else 0.)
	if "First light" in journey.data.skills: hero.charge=40.
	if "Deep breath" in journey.data.skills: hero.stamina_regen=36.
	var body=Node3D.new()
	fight.add_child(body)
	body.position=arena_center+Vector3(0,.11,-1)
	body.rotation.y=PI
	body.scale=Vector3.ONE*1.25
	guardian=preload("res://integration/cast/actor.gd").new()
	body.add_child(guardian)
	guardian.rotation.y=PI
	guardian.equip(opponent,gfx.quality<2)
	guardian.play("Draw")
	gfx.ground_contact(body)
	fight.boss_phase_changed.connect(phase_change)
	fight.animation_requested.connect(animate)
	fight.visual_effect.connect(effect)
	enemy=fight.enemy(body,opponent,[],1.0,240+20*id if seal_duel else 85+4*id)
	feedback = preload("res://integration/combat/feedback.gd").new()
	fight.add_child(feedback)
	# Journey already owns the elemental bursts. Do not request a second burst.
	feedback.bind(fight,gfx)
	feedback.register(hero,champion,champion)
	feedback.register(enemy,guardian,guardian)
	feedback.reduced_motion = shoulder.reduced
	feedback.camera_impact.connect(func(strength,_event): shoulder.impact(strength))
	fight.switch_target(hero)
	champion.play("Draw")
	guardian.play("Draw")

func phase_change(actor,phase,title):
	form=title
	if phase>1:
		actor.body.scale*=1.12
		gfx.transform_boss(actor.body.position,Color(COLORS[journey.data.stage]))
		play_sound(1)

func animate(actor,action):
	# Feedback owns phase-sampled attacks. Other clips run at authored speed.
	if actor.move!="" and actor.move==action: return
	if actor!=hero:
		guardian.play({"transform":"Transform","death":"Death","stagger":"Stagger"}.get(action,"Heavy"))
		return
	var clips={"light":"Light","heavy":"Heavy","counter":"Combo","skill":"Cast","ultimate":hero.id+"Ultimate","dodge":"RollForward","block":"Block","stagger":"Stagger","death":"Death"}
	if action=="dodge":
		champion.dash(hero.direction,hero.roll)
		gfx.field.kick(player.position,hero.direction)
		shoulder.dash()
		return
	if clips.has(action): champion.play(clips[action])

func effect(actor,event):
	if actor==hero and event==Combat.Elements.NAMES[hero.id]:
		gfx.burst(actor.body.position+Vector3.UP,selected)
		play_sound(2)
	elif event=="hit": play_sound(1)
	elif event=="parry":
		if feedback.reduced_motion: champion.play("PerfectParry")
		play_sound(2)
	elif event in ["light","heavy"]: play_sound(0)

func end_duel(won):
	feedback.unregister(hero)
	feedback.unregister(enemy)
	feedback = null
	vault.queue_free()
	vault=null
	for tile in loaded.values(): tile.show()
	gfx.rain.show()
	gfx.petals.show()
	gfx.field.show()
	shoulder.initialized=false
	champion.set_exploring(true)
	player.position=threshold
	player.velocity=Vector3.ZERO
	player.rotation.y=0
	if won:
		journey.data.hp=maxi(1,ceili(hero.hp))
		if seal_duel: notify(journey.act("boss",entrance_id))
		else:
			var token="warden"+str(entrance_id)
			if token not in journey.data.taken:
				journey.data.taken.append(token)
				journey.data.coins+=6
				notify("Warden defeated. Six coins."+journey.earn(40))
			else: notify("Sanctum cleared.")
	elif hero.hp<=0:
		journey.data.hp=50
		warp(journey.data.checkpoint)
		notify("Returned to the shrine.")
	else:
		journey.data.hp=maxi(1,ceili(hero.hp))
		notify("Left the chamber.")
	entrance_id=-1
	marker.clear_surfaces()
	fight.queue_free()
	fight=null
	hero=null
	enemy=null

func constrain_duel():
	for a in [hero,enemy]:
		var off=(a.body.position-arena_center).slide(Vector3.UP).limit_length(4.9)
		a.body.position=arena_center+off+Vector3.UP*.11

func warnings():
	marker.clear_surfaces()
	if enemy.zones.is_empty(): return
	marker.surface_begin(Mesh.PRIMITIVE_LINES,ink)
	for zone in enemy.zones:
		for r in [zone.inner,zone.outer]:
			if r<=0: continue
			for i in 48:
				for j in [i,i+1]:
					marker.surface_set_color(Color("ff5340"))
					marker.surface_add_vertex(zone.center+Vector3.UP*.12+Vector3.RIGHT.rotated(Vector3.UP,TAU*j/48)*r)
	marker.surface_end()

func _physics_process(dt):
	if confirm_exit or party.panel.visible: return
	var look = pad.orbit(dt)*(shoulder.sensitivity/.0026)
	if not panel.visible and not journal and look!=Vector2.ZERO:
		if not fight or not hero.target: yaw -= look.x
		pitch = clampf(pitch+look.y,.04,.8)
	evade_delay=maxf(0.,evade_delay-dt)
	var origin=player.position
	var v=direction()
	champion.relaxed_camera=shoulder.reduced
	if not fight:
		var heading=champion.global_rotation.y
		player.rotation.y=yaw
		champion.global_rotation.y=heading
		if room: room_step(dt,v)
		else: super(dt)
		if v.length_squared()>.01 and not panel.visible and not journal and evade_left<=0:
			champion.global_rotation.y=lerp_angle(heading,atan2(v.x,v.z),1.-exp(-18.*dt))
	else:
		tick_world(dt)
		if hero.target:
			var back=player.position-enemy.body.position
			yaw=atan2(back.x,back.z)
		elif v!=Vector3.ZERO: hero.face(player.position+v)
		if hero.roll<=0 and hero.stun<=0:
			hero.translate_by(v*dt*(2 if hero.guard or hero.move!="" else 5))
		fight.advance(dt)
		constrain_duel()
		var moving=enemy.move=="" and enemy.body.position.distance_to(player.position)>2.0
		var motion="Walk" if moving else "Idle"
		if enemy.move=="" and (not guardian.player.is_playing() or (guardian.player.current_animation in guardian.LOOPS and guardian.player.current_animation!=motion)):
			guardian.play(motion)
		warnings()
		hud.text="%s   /   %s    HP %d    %s\n%s    HP %d     Stamina %d     Charge %d\nLMB / RMB Attack    F Guard    C Counter    Space Dodge    Q Skill    R Ultimate    Esc Retreat" % [enemy.id,form,enemy.hp,enemy.move,hero.id,hero.hp,hero.stamina,hero.charge]

		if fight.finished: end_duel(hero.hp>0 and enemy.hp<=0)
	var speed=(player.position-origin).slide(Vector3.UP).length()/maxf(dt,.0001)
	if not fight or hero.move=="":
		champion.locomotion(speed if not panel.visible and speed<18 else 0.,dt)
	shoulder.running=not fight and speed>6.4 and speed<11.
	gfx.field.track(player.global_position,hero.roll>0 if fight else evade_left>0,current(player.position))
	gfx.hour=journey.data.hour
	gfx.cinematic.region=current(player.position)
	gfx.focus(shoulder.length_m+5,shoulder.tracking and not shoulder.reduced)
	gfx.climate.reduced = shoulder.reduced
	champion.wind(gfx,shoulder.reduced)
	if fight: guardian.wind(gfx,shoulder.reduced)
	orbit(dt)

func snapshot(tag):
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	var path="user://"+tag+".png"
	if img.save_png(path)!=OK: push_error("Capture failed")
	print(ProjectSettings.globalize_path(path))

func verify():
	for i in 12: await get_tree().physics_frame
	assert(champion.player.has_animation("Cut3" if champion.forest else "RenUltimate") and current(player.position)==8)
	if capturing: await snapshot("hana")
	player.position=center(0)+Vector3(0,.05,-29)
	stream(player.position)
	for i in 3: await get_tree().physics_frame
	command(KEY_E)
	assert(fight and enemy.id=="Kuroha" and journey.data.stage==0)
	if capturing:
		await get_tree().create_timer(.3).timeout
		fight.act(hero,"skill")
		await get_tree().create_timer(.28).timeout
		await snapshot("duel")
	end_duel(false)
	assert(journey.data.stage==0 and current(player.position)==0)
	if testing:
		for id in 8:
			command(KEY_1+id)
			player.position=center(id)+Vector3(0,.05,-29)
			stream(player.position)
			# Let newly streamed static bodies sync with the physics server.
			for i in 3: await get_tree().physics_frame
			command(KEY_E)
			assert(fight and enemy.id==BOSSES[id] and hero.id==champion.ROSTER[id] and guardian.rig.get_bone_count()==57 and guardian.player.has_animation("Recovery"))
			# Start at sword range and use only normal combat actions.
			player.position=enemy.body.position+Vector3.BACK*1.65
			for tick in 5400:
				if fight.finished: break
				var gap=enemy.body.position-player.position
				if gap.length()>1.6 and hero.stun<=0 and hero.roll<=0:
					hero.translate_by(gap.normalized()*(2.0 if hero.move!="" else 5.0)/60)
				var danger=enemy.move!="" and enemy.age<enemy.startup
				if danger and enemy.startup-enemy.age<.1:
					fight.act(hero,"block")
				elif hero.guard:
					fight.act(hero,"release")
				if enemy.ward<=0 and not hero.guard and (not danger or enemy.startup-enemy.age>.5):
					if hero.counter>0: fight.act(hero,"counter")
					elif hero.charge>=100: fight.act(hero,"ultimate")
					elif hero.cooldown<=0 and hero.stamina>=52: fight.act(hero,"skill")
					elif hero.stamina>32 and gap.length()<2.1: fight.act(hero,"light")
				fight.advance(1.0/60)
				constrain_duel()
			print(hero.id," vs ",enemy.id,"   HP ",hero.hp," / ",enemy.hp,"   phase ",enemy.phase)
			assert(fight.finished and enemy.hp==0 and hero.hp>0)
			_physics_process(.016)
			assert(not fight and journey.data.stage==id+1)
			await get_tree().process_frame
		assert(journey.data.coins==92)
		print("JOURNEY INTEGRATION PASS")
	for i in 10: await get_tree().physics_frame
	get_tree().quit()
