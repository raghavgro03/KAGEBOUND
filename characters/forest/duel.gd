extends Node3D

const Actor = preload("res://animations/animation_manager.gd")
const SEQUENCE = [
	["Idle","Idle",1.2], ["Cut1","Parry",0.8], ["Cut2","Dodge",0.8],
	["Recovery","Cut3",1.0], ["Parry","Cut1",0.7], ["Cut3","Hit",1.1],
	["Recovery","Recovery",0.85]
]
var lead := Actor.new()
var opponent := Actor.new()
var camera := Camera3D.new()
var phase := 0
var clock := 0.0
var turn := false
var angle := 0.0
var focus_point := Vector3.ZERO
var caption := Label.new()
var models := Actor.ROSTER + ["Sentry", "Ronin", "Warden"]
var chosen := 0
var low := false
var preview_clip := "Idle"

func _ready():
	var path := "res://world/world_manager.gd"
	if ResourceLoader.exists(path):
		var forest = load(path).new()
		add_child(forest)
		focus_point = forest.center(0) + Vector3(0,.042,-6)
		forest.stream(focus_point)
		for label in forest.find_children("*","Label3D",true,false):
			label.visible = false
	add_child(lead)
	add_child(opponent)
	lead.equip_forest("Ren")
	opponent.equip_forest("Sentry")
	lead.position = focus_point + Vector3.BACK * .87
	opponent.position = focus_point + Vector3.FORWARD * .87
	opponent.rotation.y = PI
	add_child(camera)
	camera.fov = 36
	camera.near = .035
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("293b45")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4d9ff")
	env.ambient_light_energy = .44
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = .013
	env.fog_light_color = Color("9aaebb")
	camera.environment = env
	for item in [[-39,38,1.03,Color("ffdeae")],[-25,-143,.67,Color("a3c4ff")]]:
		var light := DirectionalLight3D.new()
		add_child(light)
		light.rotation_degrees = Vector3(item[0],item[1],0)
		light.light_energy = item[2]
		light.light_color = item[3]
		light.shadow_enabled = true
	add_child(caption)
	caption.position = Vector2(28,24)
	caption.add_theme_constant_override("outline_size",5)
	caption.add_theme_font_size_override("font_size",16)
	start(0)
	frame_camera()

func start(index: int):
	phase = index
	clock = 0
	var pair: Array = SEQUENCE[phase]
	lead.perform(pair[0],pair[2],.09)
	opponent.perform(pair[1],pair[2],.09)
	caption.text = "KAGEBOUND     /     %s   ·   %s        vs        SENTRY   ·   %s      |      T   Turntable     1–7   Sequence" % [models[chosen].to_upper(),pair[0],pair[1]]

func frame_camera():
	var pivot := focus_point + Vector3.UP*.94
	if turn:
		pivot += Vector3.BACK*.87
		camera.position = pivot+Vector3(3.24*sin(angle),.23,-3.24*cos(angle))
	else:
		camera.position = pivot+Vector3(-3.34,.22,-2.31)
	camera.look_at(pivot)

func toggle_turn():
	turn = not turn
	opponent.visible = not turn
	if turn:
		preview("Idle")
	else:
		start(0)
	frame_camera()

func preview(key: String):
	preview_clip = key
	lead.perform(key)
	caption.text = "%s   /   %s   ·   %s     |     [ ]   Character     L   LOD     WASD   Footwork     T   Duel" % [models[chosen], key, "512" if low else "1024"]

func change_actor(index: int, reduced: bool):
	var next := wrapi(index,0,models.size())
	if not lead.equip_forest(models[next],reduced):
		return
	chosen = next
	low = reduced
	if turn:
		preview(preview_clip)
	else:
		start(0)

func _process(delta):
	if turn:
		angle += delta*TAU/8
		frame_camera()
	else:
		clock += delta
		if clock >= SEQUENCE[phase][2]:
			start((phase+1)%SEQUENCE.size())

func _unhandled_key_input(event):
	if event.pressed and not event.echo:
		if event.keycode == KEY_BRACKETLEFT:
			change_actor(chosen-1,low)
		elif event.keycode == KEY_BRACKETRIGHT:
			change_actor(chosen+1,low)
		elif event.keycode == KEY_L:
			change_actor(chosen,not low)
		elif turn and event.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE]:
			preview({KEY_W:"Walk",KEY_A:"StrafeLeft",KEY_S:"Backstep",KEY_D:"StrafeRight",KEY_SPACE:"Idle"}[event.keycode])
		elif event.keycode == KEY_T:
			toggle_turn()
		elif event.keycode>=KEY_1 and event.keycode<=KEY_7:
			if turn:
				toggle_turn()
			start(event.keycode-KEY_1)
