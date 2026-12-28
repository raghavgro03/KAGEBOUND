extends SceneTree

# Optional integration smoke test inside a disposable dev/testing export.
# Drive the existing game interface. Never write journey or combat state.
var host
var received := false

func _initialize():
	run.call_deferred()

func requested(actor, action):
	if actor == host.hero and action == "light":
		received = host.champion.perform("Cut1",actor.duration,.04)

func run():
	if not ResourceLoader.exists("res://journey.tscn"):
		push_error("This probe requires the combined testing game")
		quit(2)
		return
	host = load("res://journey.tscn").instantiate()
	root.add_child(host)
	for i in 12:
		await physics_frame
	host.player.position = host.center(0)+Vector3(0,.05,-29)
	host.stream(host.player.position)
	for i in 3:
		await physics_frame
	host.command(KEY_E)
	assert(host.fight and host.enemy.id=="Kuroha")
	assert(host.champion.equip_forest("Ren"))
	host.champion.rotation.y = 0
	host.fight.animation_requested.connect(requested)
	host.player.position = host.enemy.body.position+Vector3.BACK*1.65
	assert(host.fight.act(host.hero,"light") and received)
	for i in 5:
		await physics_frame
	assert(host.champion.player.current_animation=="Cut1")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("user://forest-probe.png")==OK)
	print("FOREST PROBE PASS ",host.champion.socket_world("Tip").origin)
	quit()
