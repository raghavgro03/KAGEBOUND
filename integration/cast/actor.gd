extends "res://animations/animation_manager.gd"

# The forest rig faces -Z. Keep the original +Z manager interface for both hosts.
const MOTIONS = {
	"Light":"Cut1","Heavy":"Cut3","Combo":"Cut2","PerfectParry":"Parry",
	"RollForward":"Dodge","RollBack":"Dodge","DodgeLeft":"Dodge","DodgeRight":"Dodge",
	"Stagger":"Hit","Block":"Parry","Jog":"Walk","Sprint":"Walk",
	"Draw":"Recovery","Victory":"Recovery","Revive":"Recovery","Death":"Hit",
	"Cast":"Cut2","RenUltimate":"Cut3"
}
var forest = false

func equip(character:String,low:=false) -> bool:
	forest = character in ["Ren","Sentry"]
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
	player.animation_finished.connect(_finished)
	for clip in LOOPS:
		if player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	return play("Idle")

func play(clip:StringName) -> bool:
	if not forest:
		return super.play(clip)
	var key = MOTIONS.get(clip,clip)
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
		var index := rig.find_bone(socket)
		if index >= 0:
			return rig.global_transform * rig.get_bone_global_pose(index)
	push_error("Missing socket %s" % socket)
	return Transform3D.IDENTITY
