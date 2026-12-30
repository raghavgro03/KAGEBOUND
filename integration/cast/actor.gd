extends "res://animations/animation_manager.gd"

# The forest rig faces -Z. Keep the original +Z manager interface for both hosts.
const MOTIONS = {
	"Light":"Cut1","Heavy":"Cut3","Combo":"Cut2","PerfectParry":"Parry",
	"RollForward":"Dash0","RollBack":"Dash4","DodgeLeft":"Dash6","DodgeRight":"Dash2",
	"Stagger":"Hit","Block":"Parry",
	"Victory":"Sheathe","Revive":"Recovery","Death":"Fall",
	"Cast":"Cut2","Transform":"Rise"
}
var dynamics
var forest = false
var height_m := 1.8
static var heights: Dictionary = {}
var speed_now := 0.0
const FREE_LOOPS := ["RoamIdle", "RoamWalk", "RoamJog", "RoamSprint"]
var exploring := false
var bank := 0.
var relaxed_camera := false
var last_heading := Vector3.ZERO
var neutral := Basis.IDENTITY

# Only the visual child banks into a turn. Body collision, locks and hit tests
# continue to use the host transform.
func _process(dt):
	super(dt)
	if not exploring or not model or not is_inside_tree() or dt<=0: return
	var facing = -global_basis.z.slide(Vector3.UP).normalized()
	var yaw_rate = 0.
	if not last_heading.is_zero_approx() and not facing.is_zero_approx():
		yaw_rate = last_heading.signed_angle_to(facing,Vector3.UP)/dt
	last_heading=facing
	var weight=clampf(speed_now/8.,0.,1.)
	var target = clampf(yaw_rate*.03,-.115,.115)*weight
	if player.current_animation not in FREE_LOOPS or relaxed_camera: target=0.
	bank=lerpf(bank,target,1.-exp(-10.*dt))
	model.basis=neutral*Basis(Vector3.BACK,bank)

func set_exploring(active: bool):
	exploring=active
	if dynamics: dynamics.reset()
	if not forest or not player: return
	bank=0.
	last_heading=Vector3.ZERO
	speed_now=0.
	model.basis=neutral
	var stance = "RoamIdle" if active and player.has_animation("RoamIdle") else "Idle"
	# Swap at the doorway, without interpolating through the body from
	# hip-mounted weapon space to a two-hand attack pose.
	player.play(stance,0.)
	player.advance(0.)

func roam(speed: float, dt: float):
	var current=player.current_animation
	if player.is_playing() and current not in FREE_LOOPS:
		return
	var next = "RoamIdle" if speed<.15 else ("RoamWalk" if speed<2.5 else ("RoamJog" if speed<6.7 else "RoamSprint"))
	# Different entry/exit thresholds keep uneven ground and stick jitter
	# from restarting the blend every frame at a gait boundary.
	if current=="RoamIdle" and speed<.22: next="RoamIdle"
	if current=="RoamWalk" and speed>=.10 and speed<2.72: next="RoamWalk"
	if current=="RoamJog" and speed>=2.28 and speed<7.: next="RoamJog"
	if current=="RoamSprint" and speed>=6.34: next="RoamSprint"
	var gait_speed = {"RoamWalk":1.6,"RoamJog":5.,"RoamSprint":9.}.get(next,0.)
	var cadence=clampf(speed/gait_speed,.60,1.38) if gait_speed>0. else 1.
	if current!=next or not player.is_playing():
		var phase = 0.
		if current in FREE_LOOPS and current!="RoamIdle":
			phase=player.current_animation_position/player.current_animation_length
		player.play(next,.18 if next=="RoamIdle" else .12,cadence)
		if phase>0. and next!="RoamIdle":
			player.seek(player.current_animation_length*phase,true)
	elif gait_speed>0.:
		var rate=player.get_playing_speed()/player.speed_scale
		if absf(rate-cadence)>.002:
			player.play(next,0.,lerpf(rate,cadence,1.-exp(-16.*dt)))


# Rig forward is -Z in the mesh frame, after both adapter turns.
func dash(direction: Vector3, seconds: float):
	var local := model.global_basis.orthonormalized().inverse()*direction
	var slice := posmod(roundi(atan2(local.x,-local.z)*4.0/PI),8)
	var name_dash="RoamDash%d"%slice
	if not exploring or not player.has_animation(name_dash): name_dash="Dash%d"%slice
	perform(name_dash,seconds,.034)

func locomotion(speed: float, dt: float):
	if not forest or not player or player.speed_scale<=0:
		return
	speed_now=speed
	if exploring and player.has_animation("RoamIdle"):
		roam(speed,dt)
		return
	var clip = player.current_animation
	if player.is_playing() and clip not in LOOPS and not (clip=="Brake" and speed>.25):
		return
	var next = "Idle" if speed<.15 else ("Walk" if speed<2.2 else ("Jog" if speed<6.4 else "Sprint"))
	if next=="Idle" and clip=="Sprint":
		perform("Brake",.24,.09)
		return
	if clip!=next or not player.is_playing():
		var phase=player.current_animation_position/player.current_animation_length if clip in ["Walk","Jog","Sprint"] else 0.
		player.play(next,.13)
		if next!="Idle" and phase>0: player.seek(player.current_animation_length*phase,true)
	if next=="Walk":
		update_walk_speed(speed,dt)
	elif next!="Idle":
		var rate=clampf(speed/(5. if next=="Jog" else 8.6),.66,1.32)
		player.play(next,0.,rate)

func wind(field, reduced):
	relaxed_camera=reduced
	if tailoring: tailoring.set_shader_parameter("rain",field.weather)
	if not mantle_material: return
	var local = global_basis.inverse()*Vector3(field.wind_direction.x,0,field.wind_direction.y)
	mantle_material.set_shader_parameter("still",reduced)
	mantle_material.set_shader_parameter("draft",Vector2(local.x,-local.z)*field.last_speed)
	mantle_material.set_shader_parameter("pace",clampf(speed_now/9.,0.,1.))

var outfit := ""
var simplified := false
var transformed := false

# Both GLBs use the same bind poses. Swap only the skinned surface so a
# quality change cannot reset a combo, dash, hit stop or attachment socket.
func detail(low: bool):
	if OS.has_feature("android"): low=true
	if not forest or simplified == low: return
	var scene = load("res://integration/cast/%s%s.glb"%[outfit,"_low" if low else ""]) as PackedScene
	if not scene: return
	var source=scene.instantiate()
	var donor=source.find_children("*","MeshInstance3D",true,false)[0]
	var body=rig.find_children("*","MeshInstance3D",true,false)[0]
	body.mesh=donor.mesh
	body.skin=donor.skin
	source.free()
	simplified=low
	body.material_override=null
	tailoring=null
	if not low: dress(outfit)

var wear_kasa := false
var mantle_material: ShaderMaterial

func equip(character:String,low:=false) -> bool:
	if OS.has_feature("android"): low=true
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
	if heights.is_empty():
		heights=preload("res://integration/cast/forest_manifest.json").data.body_height_m
	outfit=character
	simplified=low
	transformed=false
	height_m=heights.get(character,1.8)
	model = scene.instantiate()
	add_child(model)
	model.rotation.y += PI
	neutral=model.basis
	player = model.find_children("*","AnimationPlayer",true,false)[0]
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	dynamics=preload("res://integration/cast/plant.gd").new()
	dynamics.actor=self
	rig.add_child(dynamics)
	tailoring=null
	if not low: dress(character)
	if wear_kasa and rig.find_bone("Head") >= 0:
		var socket = BoneAttachment3D.new()
		socket.name = "KasaSocket"
		rig.add_child(socket)
		socket.bone_name = "Head"
		if character not in ["Goro","Akio"]:
			socket.add_child(preload("res://integration/rain/RainKasa.glb").instantiate())
		add_mantle()
	player.animation_finished.connect(_finished)
	for clip in LOOPS+FREE_LOOPS:
		if player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if exploring:
		set_exploring(true)
		return true
	return play("Idle")

func play(clip:StringName) -> bool:
	if clip=="Transform":
		transformed=true
		if tailoring: tailoring.set_shader_parameter("fury",1.)
	if not forest:
		return super.play(clip)
	if exploring and clip in ["Idle","Walk","Jog","Sprint"] and player.has_animation("Roam"+String(clip)):
		clip=StringName("Roam"+String(clip))
	var key = "Finish" if String(clip).ends_with("Ultimate") else MOTIONS.get(clip,clip)
	if not player.has_animation(key):
		return false
	previous = -1
	if key in ["Hit","Fall"]: dynamics.impact(6. if key=="Fall" else 4.)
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
			return preload("res://integration/cast/forest_sockets.gd").scabbard_world(rig,height_m)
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

var tailoring: ShaderMaterial
func dress(character):
	var body=rig.find_children("*","MeshInstance3D",true,false)[0]
	var original=body.mesh.surface_get_material(0)
	tailoring=ShaderMaterial.new()
	tailoring.shader=preload("res://integration/cast/silk.gdshader")
	tailoring.set_shader_parameter("dye",original.albedo_texture)
	tailoring.set_shader_parameter("relief",original.normal_texture)
	tailoring.set_shader_parameter("orm",original.roughness_texture)
	tailoring.set_shader_parameter("weave",load("res://integration/cast/weave.png"))
	var index=posmod(ROSTER.find(character),8)
	tailoring.set_shader_parameter("aura",Color(["9863ff","51f6ff","ff702b","6affba","90ddff","ff9052","ff69a5","ffca5c"][index]))
	tailoring.set_shader_parameter("fury",1. if transformed else 0.)
	body.material_override=tailoring
