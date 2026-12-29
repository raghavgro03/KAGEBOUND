extends Node3D

signal cue(clip: StringName, event: StringName)
const ROSTER = ["Ren", "Aya", "Goro", "Sora", "Yuki", "Daichi", "Hana", "Akio", "Kuroha", "Suzu", "Ibara", "Kagami", "Nuime", "Sakuya", "Rengan", "Shion"]
const LOOPS = ["Idle", "Walk", "Jog", "Sprint", "StrafeLeft", "StrafeRight", "Backstep"]
const EVENTS = {
	"Combo": {0.17:"swing", 0.5:"swing", 0.83:"swing"},
	"Light": {0.5:"swing"}, "Heavy": {0.5:"swing"},
	"PerfectParry": {0.5:"flash"}, "Cast": {0.5:"release"},
	"Land": {0.1:"dust"}, "Transform": {0.95:"reveal"}
}
var player: AnimationPlayer
var model: Node3D
var rig: Skeleton3D
var previous := -1.0

func equip(character: String, low := false) -> bool:
	if character not in ROSTER:
		return false
	var scene := load("res://assets/characters/%s%s.glb" % [character, "_low" if low else ""]) as PackedScene
	return _mount(scene, false)

func _mount(scene: PackedScene, detailed: bool) -> bool:
	if not scene:
		return false
	if model:
		player.animation_finished.disconnect(_finished)
		remove_child(model)
		model.queue_free()
	forest = detailed
	model = scene.instantiate()
	add_child(model)
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	rig = model.find_children("*", "Skeleton3D", true, false)[0]
	player.animation_finished.connect(_finished)
	var shared := player.get_animation_library("")
	player.remove_animation_library("")
	player.add_animation_library("",shared.duplicate() as AnimationLibrary)
	for clip in LOOPS:
		if not player.has_animation(clip):
			continue
		# Do not change a cached PackedScene's animation resources.
		var source := player.get_animation(clip)
		if source.loop_mode != Animation.LOOP_LINEAR:
			var local := source.duplicate() as Animation
			local.loop_mode = Animation.LOOP_LINEAR
			var library := player.get_animation_library("")
			library.remove_animation(clip)
			library.add_animation(clip,local)
	return play("Idle")

func play(clip: StringName) -> bool:
	if not player or not player.has_animation(clip):
		return false
	previous = -1.0
	player.stop(true)
	player.play(clip)
	return true

func _process(_delta):
	if not player or not player.is_playing():
		return
	_emit_until(player.current_animation, player.current_animation_position / player.current_animation_length)

func _finished(clip: StringName):
	# A short clip can cross its final cue and stop between process frames.
	_emit_until(clip, 1.0)

func _emit_until(clip: StringName, phase: float):
	var events: Dictionary = FOREST_EVENTS if forest else EVENTS
	for time in events.get(clip, {}):
		if previous < time and time <= phase:
			cue.emit(clip, events[clip][time])
	previous = phase

# Optional high-detail pipeline. Keep equip() and the legacy +Z convention intact.
const FOREST_CLIPS = {
	"Light":"Cut1", "Combo":"Cut2", "Heavy":"Cut3", "PerfectParry":"Parry",
	"RollForward":"Dodge", "Stagger":"Hit", "Jog":"Walk", "Sprint":"Walk"
}
const FOREST_EVENTS = {
	"Cut1":{0.25:"trail_open",0.73:"trail_close"},
	"Cut2":{0.20:"trail_open",0.75:"trail_close"},
	"Cut3":{0.31:"trail_open",0.79:"trail_close"},
	"Parry":{0.21:"guard_raise"}, "Recovery":{0.88:"settle"}
}
var forest := false

func equip_forest(character: String, low := false) -> bool:
	if character not in ROSTER and character not in ["Sentry","Ronin","Warden"]:
		return false
	var path := "res://assets/characters/forest/%s%s.glb" % [character, "_low" if low else ""]
	if not ResourceLoader.exists(path):
		return false
	return _mount(load(path) as PackedScene, true)

func perform(clip: StringName, seconds := 0.0, blend := 0.30) -> bool:
	if not forest or not player or seconds < 0 or blend < 0:
		return false
	var key: StringName = FOREST_CLIPS.get(clip,clip)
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
		if forest and socket == &"Scabbard":
			return preload("res://animations/forest_sockets.gd").scabbard_world(rig)
		var index := rig.find_bone(socket)
		if index >= 0:
			return rig.global_transform * rig.get_bone_global_pose(index)
	push_error("Missing socket %s" % socket)
	return Transform3D.IDENTITY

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
