extends CanvasLayer
# Two trusted LAN peers. No RPCs, scene paths or save data cross the network.
const PORT=28455
const MAGIC=0x4b420102
var net:ENetMultiplayerPeer
var remote=0
var game
var avatar
var destination=Vector3.ZERO
var heading=0.
var zone=-1
var pulse=0.
var panel=PanelContainer.new()
var status=Label.new()
var address=LineEdit.new()
var received=0
var prior_mode
var last_dash=false

func _ready():
	game=get_parent()
	layer=45
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position=Vector2(-205,-145)
	panel.custom_minimum_size=Vector2(410,290)
	panel.hide()
	var box=VBoxContainer.new()
	panel.add_child(box)
	var title=Label.new()
	title.text="  TRAVELLERS    /    2 PLAYER LAN"
	box.add_child(title)
	box.add_child(status)
	address.placeholder_text="Host IPv4 address"
	box.add_child(address)
	for pair in [["Host on this network",host],["Join by address",join],["Disconnect",stop],["Back to game",toggle]]:
		var button=Button.new()
		button.text=pair[0]
		button.pressed.connect(pair[1])
		box.add_child(button)
	status.text="  Explore and light dungeon seals together.\n  Solo duels and separate saves."

func toggle():
	if panel.visible:
		panel.hide()
		Input.mouse_mode=prior_mode
	else:
		prior_mode=Input.mouse_mode
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		panel.show()

func stop():
	if net: net.close()
	net=null
	remote=0
	zone=-1
	last_dash=false
	if avatar:
		avatar.queue_free()
		avatar=null
	status.text="  Offline"

func _exit_tree():
	if net: net.close()

func host():
	start("")

func join():
	var ip=address.text.strip_edges()
	if not ip.is_valid_ip_address() or ":" in ip:
		status.text="  Enter a valid IPv4 address."
		return
	start(ip)

func start(ip):
	stop()
	net=ENetMultiplayerPeer.new()
	net.peer_connected.connect(connected)
	net.peer_disconnected.connect(disconnected)
	var err=net.create_server(PORT,1) if ip=="" else net.create_client(ip,PORT)
	if err!=OK:
		stop()
		status.text="  Could not connect or open UDP 28455."
		return
	status.text="  Connecting…"
	if ip=="":
		status.text="  Hosting on UDP 28455"
		for local in IP.get_local_addresses():
			if local.contains(".") and not local.contains(":") and not local.begins_with("127."):
				status.text+="\n  "+local

func connected(id):
	remote=id
	status.text="  Connected • return to play"
	game.notify("A traveller joined your party.")

func disconnected(_id):
	remote=0
	zone=-1
	if avatar: avatar.hide()
	status.text="  Traveller left"
	game.notify("Party disconnected.")

func area():
	if game.fight: return 99
	if not game.room: return 0
	if game.room.has_method("light_seal"): return game.room.region+1
	return 10 if game.room.palace else 11

func snapshot():
	var b=PackedByteArray()
	b.resize(24)
	b.encode_u32(0,MAGIC)
	var p=game.player.global_position
	b.encode_float(4,p.x)
	b.encode_float(8,p.y)
	b.encode_float(12,p.z)
	b.encode_float(16,game.champion.global_rotation.y)
	b[20]=area()
	b[21]=game.selected
	b[22]=game.room.seals if b[20] in range(1,9) else 0
	b[23]=int(game.evade_left>0)
	return b

func accept(b):
	if b.size()!=24 or b.decode_u32(0)!=MAGIC or b[21]>=8: return
	var p=Vector3(b.decode_float(4),b.decode_float(8),b.decode_float(12))
	var yaw=b.decode_float(16)
	if not p.is_finite() or p.length()>220. or not is_finite(yaw): return
	received+=1
	destination=p
	heading=yaw
	zone=b[20]
	if zone!=area() or zone==99: return
	if zone in range(1,9):
		for i in 2:
			if b[22]&(1<<i) and p.distance_to(game.room.global_position+game.room.SITES[i])<2.7:
				game.room.light_seal(i)
	if not avatar:
		avatar=preload("res://integration/cast/actor.gd").new()
		game.add_child(avatar)
		var tag=Label3D.new()
		tag.text="◆   Ally"
		tag.position.y=2.35
		tag.modulate=Color("a3ffdf")
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		avatar.add_child(tag)
		avatar.hide()
	if avatar.outfit!=game.champion.ROSTER[b[21]]:
		avatar.equip(game.champion.ROSTER[b[21]],true)
		avatar.set_exploring(true)
	if not avatar.visible or avatar.position.distance_to(p)>6:
		avatar.position=p
		avatar.rotation.y=yaw
	if b[23] and not last_dash: avatar.dash(avatar.global_basis.z,.3)
	last_dash=b[23]!=0

func _process(dt):
	if not net: return
	net.poll()
	if net.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED:
		stop()
		status.text="  Connection closed. Check host and firewall."
		return
	for i in mini(net.get_available_packet_count(),64):
		var sender=net.get_packet_peer()
		var data=net.get_packet()
		if sender==remote and remote: accept(data)
	if not remote: return
	pulse-=dt
	if pulse<=0:
		pulse=.05
		net.set_target_peer(remote)
		net.transfer_mode=MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
		net.put_packet(snapshot())
	if not avatar: return
	avatar.visible=zone==area() and zone!=99 and destination.distance_to(game.player.position)>.55
	if avatar.visible:
		var old=avatar.position
		avatar.position=old.lerp(destination,1.-exp(-15.*dt))
		avatar.rotation.y=lerp_angle(avatar.rotation.y,heading,1.-exp(-17.*dt))
		avatar.locomotion((avatar.position-old).length()/maxf(dt,.001),dt)
