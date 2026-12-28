extends "res://graphics/graphics_manager.gd"

var cinematic

func golden_hour(region := 0):
	if not cinematic:
		cinematic = preload("res://integration/light/golden_hour.gd").new()
		cinematic.install(self)
	cinematic.region = clampi(region,0,8)
	cinematic.update(self)

func set_quality(level:int) -> void:
	super(level)
	if cinematic:
		cinematic.configure(self)

func _process(delta:float) -> void:
	super(delta)
	if cinematic and is_instance_valid(view) and is_instance_valid(sun):
		cinematic.update(self)

func focus(distance_m:float,enabled:bool):
	if cinematic:
		cinematic.focus(view,distance_m,enabled and quality>=2)
