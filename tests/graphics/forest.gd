extends Node3D

var game
var gfx
var combined := "--combined" in OS.get_cmdline_user_args()
var testing := "--measure" in OS.get_cmdline_user_args()
var tour := "--tour" in OS.get_cmdline_user_args()
var region := -1
var renderer := RenderingServer.get_current_rendering_method()

var bridge: Resource

func _ready():
	if combined and FileAccess.file_exists("res://integration/light/profile.gd"):
		bridge = load("res://graphics/testing_profile.gd")
		bridge.take_over_path("res://integration/light/profile.gd")
	game = load("res://journey.tscn" if combined else "res://world.tscn").instantiate()
	if not combined:
		game.file = "user://forest_study_%s.txt" % Time.get_ticks_usec()
	add_child(game)
	if combined:
		gfx = game.gfx
		game.player.position = game.center(0) + Vector3(0,.1,10)
		game.stream(game.player.position)
		game.orbit()
	else:
		game.key(KEY_ENTER)
		gfx = preload("res://graphics/graphics_manager.gd").new()
		add_child(gfx)
		game.update_cam()
		if testing:
			game.effect(game.hero.position + Vector3.FORWARD*2,1.5,"ff4961",1)
	if testing:
		for i in 6:
			await get_tree().physics_frame
		game.process_mode = Node.PROCESS_MODE_DISABLED
		gfx.process_mode = Node.PROCESS_MODE_ALWAYS
		if combined:
			gfx.set_quality(2)
		await capture("before")
	if not combined:
		gfx.bind(game.cam,game.sun)
	gfx.set_quality(2)
	gfx.golden_hour()
	gfx.set_wind(Vector2(.86,-.5),.95)
	if combined and not bridge:
		game.region_loaded.connect(dress_crowns)
		for id in game.loaded:
			dress_crowns(id,game.loaded[id])
	elif not combined:
		gfx.ground_contact(game.hero)
	if testing:
		await measure()
	elif tour and combined:
		await check_regions()

func _process(_dt):
	if gfx and gfx.cinematic:
		var id: int = game.current(game.player.position) if combined else game.stage
		if id != region:
			region = id
			gfx.golden_hour(id)

func capture(tag: String):
	for i in (3 if tag.begins_with("palette") else 10):
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "user://%s_%s_%s.png" % [renderer,"journey" if combined else "road",tag]
	if img.save_png(path) != OK:
		push_error(path)
	print(ProjectSettings.globalize_path(path))

func measure():
	await capture("after")
	for q in 3:
		gfx.set_quality(q)
		for i in 6:
			await RenderingServer.frame_post_draw
		var start := Time.get_ticks_usec()
		var calls := 0
		for i in 15:
			await RenderingServer.frame_post_draw
			calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		print("MEASURE ",renderer," ",q," ms ",(Time.get_ticks_usec()-start)/15000.0," draws ",calls/15.0)
	for i in 8:
		if combined:
			game.command(KEY_1+i)
			assert(game.selected == i)
		else:
			game.equip(i)
			assert(game.chosen == i)
		gfx.golden_hour(i)
		await capture("palette%d"%i)
	assert(gfx.set_focus(4) == (renderer == "forward_plus"))
	await capture("focus")
	gfx.set_focus(4,false)
	var anchor = game.player if combined else game.hero
	var p = gfx.sparks(anchor.global_position+Vector3(.65,1,-.3), Vector3.UP)
	await RenderingServer.frame_post_draw
	await get_tree().create_timer(.85).timeout
	assert(not is_instance_valid(p))
	game.process_mode = Node.PROCESS_MODE_INHERIT
	gfx.golden_hour(0)
	var start_z: float = anchor.position.z
	var move := InputEventKey.new()
	move.keycode = KEY_W
	move.physical_keycode = KEY_W
	move.pressed = true
	Input.parse_input_event(move)
	for i in 24:
		await get_tree().physics_frame
	move.pressed = false
	Input.parse_input_event(move)
	await get_tree().physics_frame
	assert(anchor.position.z < start_z - .2)
	print("Walked ",start_z-anchor.position.z," metres")
	await capture("walk")
	game.queue_free()
	if not combined:
		gfx.queue_free()
	set_process(false)
	for i in 3:
		await RenderingServer.frame_post_draw
	print("PASS forest")
	get_tree().quit()

# Adapter for the reference build only. World provides the actual canopy meshes.
func dress_crowns(id, tile):
	var canopy = gfx.tree_material(Color(game.COLORS[id]))
	for node in tile.get_children():
		if node is MeshInstance3D and node.mesh is CylinderMesh and node.scale.is_equal_approx(Vector3(4,2.4,4)):
			node.material_override = canopy
			node.extra_cull_margin = .7

func check_regions():
	for id in [8,7,6,5,4,3,2,1,0]:
		game.player.position = game.center(id)+Vector3(0,.1,9)
		game.player.velocity = Vector3.ZERO
		game.stream(game.player.position)
		for i in 8:
			await get_tree().physics_frame
		await capture("region%d"%id)
		assert(gfx.cinematic.region == id)
	game.player.position = game.center(0)+Vector3(0,.05,-29)
	for i in 4:
		await get_tree().physics_frame
	game.command(KEY_E)
	assert(game.fight)
	if not bridge:
		game.fight.damage.connect(func(source,victim,amount):
			if amount > 0:
				gfx.sparks(victim.body.global_position+Vector3.UP,
					victim.body.global_position-source.body.global_position)
		)
	for i in 600:
		await get_tree().physics_frame
		if game.enemy and not game.enemy.zones.is_empty():
			game.process_mode = Node.PROCESS_MODE_DISABLED
			await capture("warning")
			print("PASS region tour and live warning")
			get_tree().quit()
			return
	push_error("No telegraph captured")
	get_tree().quit(1)
