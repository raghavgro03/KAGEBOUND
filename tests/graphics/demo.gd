extends Node3D

var fx := preload("res://graphics/graphics_manager.gd").new()
var camera := Camera3D.new()

func _ready():
	add_child(camera)
	add_child(fx)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	fx.bind(camera, sun)
	for q in 4:
		fx.set_quality(q)
		assert(sun.shadow_enabled == (q > 0))
