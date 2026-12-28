extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var gfx = preload("res://graphics/graphics_manager.gd").new()
	var camera := Camera3D.new()
	var lamp := DirectionalLight3D.new()
	root.add_child(camera)
	root.add_child(lamp)
	root.add_child(gfx)
	gfx.set_wind(Vector2(3,-4),1.5)
	gfx.bind(camera,lamp)
	gfx.golden_hour()
	assert(camera.environment.reflected_light_source == Environment.REFLECTION_SOURCE_SKY)
	var crown = gfx.tree_material(Color.WHITE)
	var points: Array[Transform3D] = [Transform3D.IDENTITY]
	var batch = gfx.grass_patch(points)
	root.add_child(batch)
	for tier in 3:
		gfx.set_quality(tier)
		assert(lamp.shadow_enabled == (tier > 0))
		assert(batch.visibility_range_end == [16,26,42][tier])
	for id in 9:
		gfx.golden_hour(id)
		assert(gfx.cinematic.region == id)
	gfx.set_weather(1)
	gfx._process(5)
	for material in [crown,gfx.surfaces.foliage,gfx.surfaces.water]:
		assert(material.get_shader_parameter("wind_dir").is_equal_approx(Vector2(.6,-.8)))
		assert(material.get_shader_parameter("wind") == 2)
	gfx.set_wind(Vector2.ZERO,0)
	assert(crown.get_shader_parameter("wind") == 0)
	var tex := GradientTexture2D.new()
	gfx.set_ground(tex,tex,tex,3)
	assert(gfx.surfaces.terrain.get_shader_parameter("mapped"))
	gfx.set_ground(null,null,null)
	assert(not gfx.surfaces.terrain.get_shader_parameter("mapped"))
	batch.free()
	assert(gfx.patches.is_empty())
	gfx.bind(camera,lamp)
	assert(not gfx.cinematic)
	assert(gfx.env.sky.sky_material == gfx.clouds)
	print("PASS profile, regions, material interface, wind, LOD and rebind")
	quit()
