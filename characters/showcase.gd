extends Node3D

var actor = preload("res://animations/animation_manager.gd").new()
var camera := Camera3D.new()
var roster := OptionButton.new()
var clips := OptionButton.new()
var low := CheckButton.new()
var yaw := -0.42
var pitch := 0.13
var distance := 3.25

func _ready():
	add_child(actor)
	add_child(camera)
	camera.fov = 43
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("192036")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("c4ceff")
	sky.ambient_light_energy = 0.52
	camera.environment = sky
	for a in [35,-145]:
		var sun := DirectionalLight3D.new()
		add_child(sun)
		sun.rotation_degrees = Vector3(-38,a,0)
		sun.light_energy = 1.25
	var stage := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.45
	disc.bottom_radius = 1.48
	disc.height = 0.08
	stage.mesh = disc
	stage.position.y = -0.04
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("39435e")
	stage.material_override = mat
	add_child(stage)
	var bar := HBoxContainer.new()
	bar.position = Vector2(24,24)
	add_child(bar)
	for item in actor.ROSTER:
		roster.add_item(item)
	low.text = "Low LOD"
	var replay := Button.new()
	replay.text = "Replay"
	for control in [roster,clips,replay,low]:
		bar.add_child(control)
	roster.item_selected.connect(refresh)
	low.toggled.connect(func(_v): refresh(roster.selected))
	clips.item_selected.connect(select_clip)
	replay.pressed.connect(func(): actor.play(clips.get_item_text(clips.selected)))
	refresh(0)
	orbit()

func refresh(i):
	actor.equip(actor.ROSTER[i],low.button_pressed)
	distance = 7.0 if i >= 8 else 3.9
	orbit()
	clips.clear()
	for clip in actor.player.get_animation_list():
		clips.add_item(clip)
		if clip == "Idle":
			clips.select(clips.item_count-1)

func orbit():
	var pivot := Vector3.UP * 1.02
	camera.position = pivot + Vector3(sin(yaw)*cos(pitch), sin(pitch), cos(yaw)*cos(pitch))*distance
	camera.look_at(pivot)

func _unhandled_input(event):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		yaw -= event.relative.x*.009
		pitch = clampf(pitch+event.relative.y*.009,-1.3,1.3)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(1,distance-.25)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(8,distance+.25)
	orbit()

func select_clip(index: int):
	var clip := clips.get_item_text(index)
	if roster.selected < 8:
		distance = 6.4 if clip.ends_with("Ultimate") or clip in ["Combo","Heavy","Light","Victory","Cast"] else 3.9
		orbit()
	actor.play(clip)
