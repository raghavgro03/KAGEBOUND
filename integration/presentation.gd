extends Node

const Actor = preload("res://integration/cast/actor.gd")
var gfx = preload("res://integration/light/profile.gd").new()

func bind(game):
	add_child(gfx)
	gfx.bind(game.cam,game.sun)
	gfx.golden_hour(game.stage)
	gfx.hour = 7.75
	gfx.day_seconds = 360
	var rng = RandomNumberGenerator.new()
	rng.seed = 512
	for region in game.land.get_children():
		preload("res://integration/cedar/dress.gd").road(game,region,region.get_index())
		var points:Array[Transform3D] = []
		for i in 450:
			var x = rng.randf_range(4.64,6.2)*(1 if i%2 else -1)
			var origin = Vector3(x,0,rng.randf_range(-30.88,10.88))
			points.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),origin))
		var grass = gfx.grass_patch(points)
		grass.visibility_range_end = 66
		region.add_child(grass)
		var positions = []
		for z in [4,-9,-21]:
			for side in [-1,1]:
				positions.append(Vector3(4.94*side,0,z))
		gfx.climate.dress(region,positions)
	# Swap after the kit has classified the original materials.
	for key in ["bba795","ad9c94","cdbba5"]:
		var old = game.materials[key]
		for region in game.land.get_children():
			for node in region.get_children():
				if node is MultiMeshInstance3D and node.material_override == old:
					node.material_override = gfx.climate.slate
		game.materials[key] = gfx.climate.slate

static func costume(root,character,low=true,wear_kasa=false):
	var actor = root.get_node_or_null("Costume")
	if not actor:
		actor = Actor.new()
		actor.name = "Costume"
		root.add_child(actor)
		actor.rotation.y = PI
	actor.wear_kasa = wear_kasa
	if not actor.equip(character,low):
		push_error("Missing imported model: "+character)
	return actor

static func dress_npcs(tile):
	var roles = {"elder":"Daichi","smith":"Goro","merchant":"Aya","healer":"Hana","scout":"Sora"}
	for point in tile.points:
		if not point.has_meta("role"):
			continue
		for node in point.get_children():
			if node is MeshInstance3D:
				node.hide()
		var actor = costume(point,roles[point.get_meta("role")])
		actor.rotation.y = -sign(point.position.x)*PI/2

func action(body,clip):
	var actor = body.get_node_or_null("Costume")
	if actor:
		actor.play(clip)

func gait(body,walking,running=false):
	var actor = body.get_node_or_null("Costume")
	if not actor:
		return
	var player = actor.player
	var next = ("Sprint" if running else "Jog") if walking else "Idle"
	if actor.forest and walking: next = "Walk"
	if player.is_playing() and (player.current_animation==next or player.current_animation not in actor.LOOPS):
		return
	player.play(next,.16)

var last_hero_position := Vector3.ZERO

func update(game):
	gfx.cinematic.region = game.stage
	gfx.climate.reduced = game.shoulder.reduced
	gfx.focus(game.shoulder.length_m+4,game.shoulder.tracking and not game.shoulder.reduced)
	var hero = game.hero
	var mantle = hero.get_node("Costume").mantle_material
	if mantle: mantle.set_shader_parameter("still",game.shoulder.reduced)
	var dt=game.get_physics_process_delta_time()
	var travel=hero.position-last_hero_position
	last_hero_position=hero.position
	travel.y=0
	var speed=travel.length()/dt
	var moving=speed>.1 and speed<20 and game.move_dir().length_squared()>.01
	gait(hero,moving,Input.is_key_pressed(KEY_SHIFT))
	if moving:
		hero.get_node("Costume").update_walk_speed(speed,dt)
	for foe in game.foes:
		var body = foe.p
		var distance = body.position.distance_to(hero.position)
		var active = game.foes.size()==1 if foe.boss else distance<10
		if foe.wind>0 and not body.has_meta("winding"):
			body.set_meta("winding",true)
			action(body,"Heavy")
		elif foe.wind<=0 and body.has_meta("winding"):
			body.remove_meta("winding")
		gait(body,active and distance>1.7 and foe.wind<=0)
