extends SceneTree

# Use Godot --fixed-fps 24 --write-movie /tmp/duel.avi -s this script.
var stage
var frame := 0

func _initialize():
	stage = load("res://characters/forest/duel.tscn").instantiate()
	root.add_child.call_deferred(stage)

func _process(_delta):
	if not stage.is_node_ready():
		return false
	if frame == 0:
		stage.caption.hide()
		stage.toggle_turn()
	if frame == 192:
		stage.toggle_turn()
	frame += 1
	return frame >= 352
