extends Node3D

const Region = preload("res://world/region.gd")
const NAMES = ["Forest of Lost Souls","Abandoned Bell Temple","Poisoned Bamboo Valley","Palace of Mirrors","Forgotten Puppet Village","Valley of Eternal Dreams","Floating Ruins","Eclipse Citadel","Hana Village"]
const BOSSES = ["Kuroha","Suzu","Ibara","Kagami","Nuime","Sakuya","Rengan","Shion","Training ground"]
const COLORS = ["80528e","cf5742","83b94c","92dbfc","c63b46","c083da","eab855","984fde","f299af"]
const GRID = [0,7,3,1,8,4,2,6,5]
@export var standalone = false
@export var terrain_material: Material
var loaded = {}
var pavilion: Node3D
var player: CharacterBody3D
var camera: Camera3D
var hud: Label

func center(id):
	var n = GRID.find(id)
	return Vector3(n%3-1,0,floori(n/3.0)-1)*80

func current(p):
	return GRID[clampi(roundi(p.z/80),-1,1)*3+clampi(roundi(p.x/80),-1,1)+4]

func stream(p):
	for id in GRID:
		var d = (center(id)-p).abs()
		if max(d.x,d.z)<72 and not loaded.has(id):
			var tile = Region.new()
			tile.position = center(id)
			tile.terrain = terrain_material
			tile.pavilion = pavilion
			add_child(tile)
			loaded[id] = tile
			tile.build(id,COLORS[id],BOSSES[id])
		elif max(d.x,d.z)>82 and loaded.has(id):
			loaded[id].queue_free()
			loaded.erase(id)

func _exit_tree():
	if pavilion:
		pavilion.free()

func _ready():
	var doc = GLTFDocument.new()
	var data = GLTFState.new()
	if doc.append_from_file("res://assets/world/pavilion.glb",data)!=OK:
		push_error("Missing pavilion")
		return
	pavilion = doc.generate_scene(data)
	stream(Vector3.ZERO)
	if not standalone:
		return
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52,-32,0)
	sun.shadow_enabled = true
	add_child(sun)
	var sky = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("f9d9bf")
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("aaa0bb")
	sky.environment.fog_enabled = true
	sky.environment.fog_density = .021
	add_child(sky)
	player = CharacterBody3D.new()
	add_child(player)
	player.position = Vector3(0,.2,6)
	var shape = CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.height = 1.8
	shape.position.y = .9
	player.add_child(shape)
	camera = Camera3D.new()
	player.add_child(camera)
	camera.position.y = 1.65
	var layer = CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	layer.add_child(hud)
	hud.position = Vector2(24,24)
	hud.add_theme_constant_override("outline_size",7)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event):
	if not player:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-event.relative.x*.003)
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*.003,-1.3,1.3)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func axis(a,b):
	return int(Input.is_physical_key_pressed(a))-int(Input.is_physical_key_pressed(b))

func _physics_process(delta):
	if not player:
		return
	var v = player.basis*Vector3(axis(KEY_D,KEY_A),0,axis(KEY_S,KEY_W)).normalized()
	v *= 10 if Input.is_key_pressed(KEY_SHIFT) else 5
	v.y = player.velocity.y-24*delta
	player.velocity = v
	player.move_and_slide()
	player.position = player.position.clamp(Vector3(-119,-5,-119),Vector3(119,50,119))
	stream(player.position)
	hud.text = NAMES[current(player.position)]
