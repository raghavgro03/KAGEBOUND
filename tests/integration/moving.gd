extends SceneTree

func _initialize():
	call_deferred("run")

func key(code, pressed):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	var explore := "journey" in OS.get_cmdline_user_args()
	current_scene = null
	var title = load("res://world.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	var entry := KEY_J if explore else KEY_ENTER
	key(entry,true)
	if explore:
		await scene_changed
	key(entry,false)
	var strafe := "strafe" in OS.get_cmdline_user_args()
	if strafe:
		if explore:
			current_scene.gfx.set_quality(0)
		else:
			title.quality(true)
			title.hero.position.z=10.6
	for i in 12: await RenderingServer.frame_post_draw
	var actor = current_scene.player if explore else title.hero
	var pos = actor.global_position
	var origin=pos
	var metres := 0.0
	var samples := []
	var start := Time.get_ticks_usec()
	var last := start
	var held := 0
	while last-start < 60000000:
		var next = [KEY_W,KEY_D,KEY_S,KEY_A][int((last-start)/1000000.0)%4]
		if strafe:
			next=held if held else KEY_D
			if absf(pos.x-origin.x)>1.25:
				next=KEY_A if pos.x>origin.x else KEY_D
		if next != held:
			if held: key(held,false)
			held = next
			key(held,true)
		await RenderingServer.frame_post_draw
		if not explore and title.state!="play":
			key(held,false)
			push_error("Campaign left gameplay during measurement")
			quit(1)
			return
		var now := Time.get_ticks_usec()
		samples.append((now-last)*.001)
		last = now
		metres += actor.global_position.distance_to(pos)
		pos = actor.global_position
	key(held,false)
	print("LIVE ",entry," metres ",metres," seconds ",(last-start)*.000001)
	preload("res://tests/integration/stats.gd").report(samples,root)
	quit(0 if metres>5 else 1)
