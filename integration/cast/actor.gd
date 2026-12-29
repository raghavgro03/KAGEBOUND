extends "res://animations/animation_manager.gd"

# The forest rig faces -Z. Keep the original +Z manager interface for both hosts.
const MOTIONS = {
	"Light":"Cut1","Heavy":"Cut3","Combo":"Cut2","PerfectParry":"Parry",
	"RollForward":"Dodge","RollBack":"Dodge","DodgeLeft":"Dodge","DodgeRight":"Dodge",
	"Stagger":"Hit","Block":"Parry","Jog":"Walk","Sprint":"Walk",
	"Draw":"Recovery","Victory":"Recovery","Revive":"Recovery","Death":"Hit",
	"Cast":"Cut2","Transform":"Recovery"
}
var forest = false
var wear_kasa := false
var mantle_material: ShaderMaterial

func equip(character:String,low:=false) -> bool:
	forest = character in ROSTER or character in ["Sentry","Warden","Ronin"]
	if not forest:
		return super.equip(character,low)
	var scene = load("res://integration/cast/%s%s.glb"%[character,"_low" if low else ""]) as PackedScene
	if not scene:
		return false
	if model:
		player.animation_finished.disconnect(_finished)
		remove_child(model)
		model.queue_free()
	model = scene.instantiate()
	add_child(model)
	model.rotation.y += PI
	player = model.find_children("*","AnimationPlayer",true,false)[0]
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	if wear_kasa and rig.find_bone("Head") >= 0:
		var socket = BoneAttachment3D.new()
		socket.name = "KasaSocket"
		rig.add_child(socket)
		socket.bone_name = "Head"
		socket.add_child(preload("res://integration/rain/RainKasa.glb").instantiate())
		add_mantle()
	player.animation_finished.connect(_finished)
	for clip in LOOPS:
		if player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	return play("Idle")

func play(clip:StringName) -> bool:
	if not forest:
		return super.play(clip)
	var key = "Cut3" if String(clip).ends_with("Ultimate") else MOTIONS.get(clip,clip)
	if not player.has_animation(key):
		return false
	previous = -1
	if player.current_animation==key:
		player.stop(true)
	player.play(key,.1)
	return true
func perform(clip: StringName, seconds := 0.0, blend := 0.30) -> bool:
	if not forest or not player or seconds < 0 or blend < 0:
		return false
	var key: StringName = MOTIONS.get(clip,clip)
	if not player.has_animation(key):
		return false
	var speed: float = player.get_animation(key).length / seconds if seconds > 0 else 1.0
	previous = -1.0
	if player.current_animation == key:
		player.stop(true)
	player.play(key,blend,speed)
	return true

func socket_world(socket: StringName) -> Transform3D:
	if rig:
		if socket == &"Scabbard":
			return preload("res://integration/cast/forest_sockets.gd").scabbard_world(rig)
		var index := rig.find_bone(socket)
		if index >= 0:
			return rig.global_transform * rig.get_bone_global_pose(index)
	push_error("Missing socket %s" % socket)
	return Transform3D.IDENTITY

const FOREST_EVENTS = {
	"Cut1":{0.25:"trail_open",0.73:"trail_close"},
	"Cut2":{0.20:"trail_open",0.75:"trail_close"},
	"Cut3":{0.31:"trail_open",0.79:"trail_close"},
	"Parry":{0.21:"guard_raise"}, "Recovery":{0.88:"settle"}
}
func _emit_until(clip: StringName, phase: float):
	var events: Dictionary = FOREST_EVENTS if forest else EVENTS
	for time in events.get(clip, {}):
		if previous < time and time <= phase:
			cue.emit(clip, events[clip][time])
	previous = phase

# Retiming a loop must preserve its phase and never override an action or hold.
# The forest set has one walk clip. Limit cadence until run clips are available.
func update_walk_speed(metres_per_second: float, dt: float) -> void:
	if not forest or not player or player.current_animation != &"Walk":
		return
	if player.speed_scale <= 0 or not player.is_playing() or dt <= 0:
		return
	var rate := player.get_playing_speed() / player.speed_scale
	var goal := clampf(metres_per_second / 3.6, .78, 1.65)
	var next := lerpf(rate,goal,1.0-exp(-14.0*dt))
	if absf(rate-goal) > .001:
		player.play(&"Walk",0.0,next)

# A narrow, split travelling mantle anchored to the chest, clear of both hands.
func add_mantle():
	var socket = BoneAttachment3D.new()
	socket.name = "MantleSocket"
	rig.add_child(socket)
	socket.bone_name = "Chest"
	var cloth = MeshInstance3D.new()
	var cloth_mesh = PlaneMesh.new()
	cloth_mesh.orientation = PlaneMesh.FACE_Z
	cloth_mesh.size = Vector2(.49,.85)
	cloth_mesh.subdivide_width = 16
	cloth_mesh.subdivide_depth = 22
	cloth.mesh = cloth_mesh
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://integration/rain/mantle.gdshader")
	cloth.material_override = mat
	mantle_material = mat
	cloth.position = Vector3(0,-.124,.244)
	cloth.extra_cull_margin = .45
	socket.add_child(cloth)
