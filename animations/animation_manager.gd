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
	if not scene:
		return false
	if model:
		player.animation_finished.disconnect(_finished)
		remove_child(model)
		model.queue_free()
	model = scene.instantiate()
	add_child(model)
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	rig = model.find_children("*", "Skeleton3D", true, false)[0]
	player.animation_finished.connect(_finished)
	for clip in LOOPS:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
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
	for time in EVENTS.get(clip, {}):
		if previous < time and time <= phase:
			cue.emit(clip, EVENTS[clip][time])
	previous = phase
