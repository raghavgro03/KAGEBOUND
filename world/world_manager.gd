extends Node3D

signal region_loaded(id: int, tile: NavigationRegion3D)
signal region_unloading(id: int, tile: NavigationRegion3D)

const Region = preload("res://world/region.gd")
const NAMES = ["Forest of Lost Souls","Abandoned Bell Temple","Poisoned Bamboo Valley","Palace of Mirrors","Forgotten Puppet Village","Valley of Eternal Dreams","Floating Ruins","Eclipse Citadel","Hana Village"]
const BOSSES = ["Kuroha","Suzu","Ibara","Kagami","Nuime","Sakuya","Rengan","Shion","Training ground"]
const COLORS = ["80528e","cf5742","83b94c","92dbfc","c63b46","c083da","eab855","984fde","f299af"]
const GRID = [0,7,3,1,8,4,2,6,5]
@export var standalone = false
@export var terrain_material: Material
var surfaces
var loaded = {}
var parked := {}
var links = {}
var exposure = 0.0
var pavilion: Node3D
var player: CharacterBody3D
var camera: Camera3D
var hud: Label

func center(id):
	var n = GRID.find(id)
	return Vector3(n%3-1,0,floori(n/3.0)-1)*80

func current(p):
	return GRID[clampi(roundi(p.z/80),-1,1)*3+clampi(roundi(p.x/80),-1,1)+4]

func sync_links():
	for id in loaded:
		for other in loaded:
			if other<=id or center(id).distance_to(center(other))!=80:
				continue
			var key = Vector2i(id,other)
			if links.has(key):
				continue
			var link = NavigationLink3D.new()
			link.start_position = center(id).lerp(center(other),.475)+Vector3.UP*.5
			link.end_position = center(id).lerp(center(other),.525)+Vector3.UP*.5
			add_child(link)
			links[key] = link
	for key in links.keys():
		if not loaded.has(key.x) or not loaded.has(key.y):
			links[key].queue_free()
			links.erase(key)

func prepare_tile(id):
	var tile = Region.new()
	tile.position = center(id)
	tile.terrain = terrain_material
	tile.pavilion = pavilion
	tile.surfaces = surfaces
	add_child(tile)
	# Register the final world transform before parking can suppress notifications.
	tile.force_update_transform()
	tile.build(id,COLORS[id],BOSSES[id],false)
	return tile

func stream(p):
	var changed = false
	for id in GRID:
		var d = (center(id)-p).abs()
		if max(d.x,d.z)<72 and not loaded.has(id):
			var tile = parked[id]
			parked.erase(id)
			# Diagnostic cell changes require rebatching the next activation.
			if tile.scenery.cell_override != clampi(get_tree().get_meta("cedar_cell",0),0,80):
				tile.free()
				tile = prepare_tile(id)
			loaded[id] = tile
			tile.set_active(true,journey.data.taken)
			region_loaded.emit(id,tile)
			changed = true
		elif max(d.x,d.z)>82 and loaded.has(id):
			region_unloading.emit(id,loaded[id])
			parked[id] = loaded[id]
			parked[id].set_active(false)
			loaded.erase(id)
			changed = true
	if changed:
		sync_links()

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
	# The grid is fixed. Construct each static tile once at level load.
	for id in GRID:
		parked[id] = prepare_tile(id)
		parked[id].set_active(false)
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
	panel = TextureRect.new()
	layer.add_child(panel)
	panel.position = Vector2(380,70)
	panel.size = Vector2(880,570)
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var art = Image.new()
	if art.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://art/28.jpg"))==OK:
		panel.texture = ImageTexture.create_from_image(art)
	for i in 9:
		var pin = Label.new()
		panel.add_child(pin)
		pin.position = Vector2([168,141,146,707,711,739,435,440,428][i],[171,312,472,169,318,485,515,102,276][i])
		pin.text = "◆ "+str(i+1)
		pin.add_theme_constant_override("outline_size",8)
		pin.add_theme_font_size_override("font_size",22)
	panel.hide()
	hud = Label.new()
	hud.add_theme_color_override("font_color",Color("ffedbe"))
	hud.add_theme_font_size_override("font_size",19)
	layer.add_child(hud)
	hud.position = Vector2(24,24)
	hud.add_theme_constant_override("outline_size",7)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event):
	if not player:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		command(event.keycode)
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
	tick_world(delta)
	if not player:
		return
	if panel.visible:
		display(delta)
		return
	var v = player.basis*Vector3(axis(KEY_D,KEY_A),0,axis(KEY_S,KEY_W)).normalized()
	v *= 10 if Input.is_key_pressed(KEY_SHIFT) else 5
	v.y = player.velocity.y-24*delta
	player.velocity = v
	player.move_and_slide()
	player.position = player.position.clamp(Vector3(-119,-5,-119),Vector3(119,50,119))
	stream(player.position)
	if current(player.position)==2 and player.position.distance_to(center(2)+Vector3(18,0,12))<6:
		exposure += delta
		if exposure>=.1:
			exposure -= .1
			journey.data.hp -= 1
			if journey.data.hp<=0:
				journey.data.hp = 50
				warp(journey.data.checkpoint)
	display(delta)

var journey = preload("res://quests/journey.gd").new()
var focus: Marker3D
var panel: TextureRect
var note = ""
var timer = 0.0
var journal = false
const LINES = {
	"merchant":"Ume's stock   1 Buy tonic (4)    2 Sell herb (3)",
	"smith":"Two iron and six coins. Shall I forge Stormfang?   1 Forge",
	"healer":"Rest here for two coins.   1 Heal",
	"elder":"The fever spreads. Will you gather herbs?   1 For coin    2 For remedies",
	"scout":"The river took my tools.   1 Discuss River Crossing"
}

func notify(message):
	note = message
	timer = 5

func nearby():
	var closest = null
	var distance = 3.25
	for tile in loaded.values():
		for point in tile.points:
			if not point.visible or point.get_meta("kind") in ["place","enemy"]:
				continue
			var d = point.global_position.distance_to(player.global_position)
			if d<distance:
				distance = d
				closest = point
	return closest

func warp(id):
	if id not in journey.data.visited:
		notify("Bind that shrine first.")
		return
	focus = null
	player.position = center(id)+Vector3(0,.25,-9)
	player.velocity = Vector3.ZERO
	stream(player.position)
	panel.hide()

func load_latest():
	var files = []
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("kage_world_") and f.ends_with(".json"):
			files.append("user://"+f)
	files.sort()
	files.reverse()
	if files.is_empty() and FileAccess.file_exists("user://eclipse_progress.txt"):
		files.append("user://eclipse_progress.txt")
	for f in files:
		if journey.restore(f):
			warp(journey.data.checkpoint)
			notify("Resumed at checkpoint.")
			return
	notify("No compatible snapshot found.")

func command(key):
	if key==KEY_M:
		panel.visible = not panel.visible
		focus = null
		return
	if panel.visible:
		if key>=KEY_1 and key<=KEY_9:
			warp(key-KEY_1)
		return
	if key==KEY_E:
		var point = nearby()
		focus = null
		if not point:
			return
		var kind = point.get_meta("kind")
		if kind=="npc":
			focus = point
		else:
			notify(journey.act(kind,point.get_meta("region")))
	elif key in [KEY_1,KEY_2] and is_instance_valid(focus):
		if focus==nearby():
			notify(journey.act(focus.get_meta("role"),focus.get_meta("region"),key-KEY_1+1))
		focus = null
	elif key==KEY_J:
		journal = not journal
	elif key==KEY_F5:
		notify("Snapshot saved." if journey.save_new()!="" else "Save failed.")
	elif key==KEY_F9:
		load_latest()
	elif key==KEY_R:
		warp(journey.data.checkpoint)
	elif key in [KEY_C,KEY_H,KEY_I]:
		notify(journey.act({KEY_C:"craft",KEY_H:"drink",KEY_I:"equip"}[key]))

func tick_world(delta):
	var d = journey.data
	d.hour = fmod(d.hour+delta/15,24)
	for tile in loaded.values():
		for point in tile.points:
			if point.has_meta("home"):
				var home = point.get_meta("home")
				var dest = home
				if d.hour<6 or d.hour>=19:
					dest.x += sign(home.x)*1.5
					dest.z += 1.5
				elif d.hour>=12 and d.hour<14:
					dest.z -= 3
				point.position = point.position.move_toward(dest,delta)
			elif point.get_meta("kind") in ["chest","herb"]:
				point.visible = point.get_meta("kind")+str(tile.index) not in d.taken

func display(delta):
	var d = journey.data
	timer -= delta
	var id = current(player.position)
	var bearing = ["N","NE","E","SE","S","SW","W","NW"][posmod(roundi(-player.rotation.y/(PI/4)),8)]
	var lines = PackedStringArray()
	if panel.visible:
		lines.append("KAGEBOUND   /   M close\nTravel to a bound shrine\n")
		for i in 9:
			panel.get_child(i).modulate = Color("66ffff") if i==id else Color("ffcc60") if i in d.visited else Color("dddddd")
			lines.append("%d   %s   %s" % [i+1,NAMES[i],"◆" if i==id else "●" if i in d.visited else "–"])
		lines.append("\n◆ Here     ● Bound     – Locked")
	else:
		lines.append("%s    %02d:00    HP %d    %d coins" % [NAMES[id]+"    "+bearing,int(d.hour),d.hp,d.coins])
		lines.append("The Seven Seals   •   Seek "+BOSSES[d.stage]+" at "+NAMES[d.stage] if d.stage<8 else "Dawn restored")
		lines.append("M Map    J Journal & pack    E Interact    F5 Save    F9 Load    R Return")
		if journal:
			lines.append("\nBeyond each red gate, cross the bridge and touch the seal.")
			lines.append("Fever in Hana   /   "+["Speak to Genzo","Bring Genzo two herbs","Complete"][d.medicine])
			lines.append("River Crossing   /   "+["Find Tomoe","Recover cave iron in Lost Souls and return","Complete"][d.river])
			lines.append("Herbs %d    Iron %d    Tonics %d    Blade %s" % [d.herbs,d.ore,d.tonic,"equipped" if d.equipped else "packed" if d.blade else "none"])
			lines.append("C Brew (2 herbs)    H Drink    I Equip or stow    Shift Sprint")
		var point = nearby()
		if point:
			lines.append("\nE   "+point.get_meta("title"))
		if is_instance_valid(focus) and point==focus:
			lines.append(LINES[focus.get_meta("role")])
		else:
			focus = null
	if timer>0:
		lines.append(note)
	hud.text = "\n".join(lines)
