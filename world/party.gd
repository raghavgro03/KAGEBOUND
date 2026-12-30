extends CanvasLayer
# Host plus three trusted LAN guests. No RPCs, scene paths or save data cross the network.
const PORT=28455
const MAGIC=0x4b420104
const SIZE=32
var net:ENetMultiplayerPeer
var hosting=false
var links={}
var roster={}
var allies={}
var host_info=""
var game
class Ally:
	var avatar
	var destination=Vector3.ZERO
	var heading=0.
	var zone=-1
	var speed=0.
	var dash=false
	var label=Label3D.new()
var pulse=0.
var panel=PanelContainer.new()
var status=Label.new()
var address=LineEdit.new()
var received=0
var prior_mode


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
	title.text="  TRAVELLERS    /    4 PLAYER LAN"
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
	links.clear()
	roster.clear()
	for id in allies.keys(): remove_ally(id)
	host_info=""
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
	hosting=ip==""
	var err=net.create_server(PORT,3) if ip=="" else net.create_client(ip,PORT)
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
		host_info=status.text

func refresh():
	status.text=(host_info if hosting else "  Connected")+"   •   %d / 4"%(1+allies.size())

func connected(id):
	links[id]=true
	game.notify("A traveller joined your party.")

func remove_ally(id):
	var a=allies.get(id)
	if a and a.avatar: a.avatar.queue_free()
	allies.erase(id)
	refresh()

func disconnected(id):
	links.erase(id)
	roster.erase(id)
	remove_ally(id)
	game.notify("A traveller left.")

func area():
	if game.fight: return 99
	if not game.room: return 0
	if game.room.has_method("light_seal"): return game.room.region+1
	return 10 if game.room.palace else 11

func snapshot():
	var b=PackedByteArray()
	b.resize(SIZE)
	b.encode_u32(0,MAGIC)
	var p=game.player.global_position
	b.encode_float(4,p.x)
	b.encode_float(8,p.y)
	b.encode_float(12,p.z)
	b.encode_float(16,game.champion.global_rotation.y)
	b[20]=area()
	b[21]=game.selected
	b[22]=game.room.seals if b[20] in range(1,9) else 0
	b[23]=int(game.evade_left>0) | (int(game.champion.dynamics.airborne)<<1)
	b.encode_u32(24,net.get_unique_id())
	b[28]=clampi(int(game.journey.data.hp),0,100)
	b[29]=clampi(roundi(game.champion.speed_now*10.),0,220)
	return b

func valid(b):
	if b.size()!=SIZE or b.decode_u32(0)!=MAGIC or b[21]>=8: return false
	if b[20]>11 and b[20]!=99: return false
	var p=Vector3(b.decode_float(4),b.decode_float(8),b.decode_float(12))
	return p.is_finite() and p.length()<220. and is_finite(b.decode_float(16)) and b[22]<4

func accept(id,b):
	if not allies.has(id):
		allies[id]=Ally.new()
		refresh()
	var a=allies[id]
	var p=Vector3(b.decode_float(4),b.decode_float(8),b.decode_float(12))
	received+=1
	a.destination=p
	a.heading=b.decode_float(16)
	a.zone=b[20]
	a.speed=b[29]*.1
	if a.zone!=area() or a.zone==99: return
	if a.zone in range(1,9):
		for i in 2:
			if b[22]&(1<<i) and p.distance_to(game.room.global_position+game.room.SITES[i])<2.7:
				game.room.light_seal(i)
	if not a.avatar:
		a.avatar=preload("res://integration/cast/actor.gd").new()
		game.add_child(a.avatar)
		a.label.position.y=2.35
		a.label.modulate=Color("a3ffdf")
		a.label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		a.label.visibility_range_end=32.
		a.avatar.add_child(a.label)
		a.avatar.hide()
	var actor=a.avatar
	var hero=game.champion.ROSTER[b[21]]
	if actor.outfit!=hero:
		actor.equip(hero,true)
		actor.set_exploring(true)
	a.label.text="◆  %s   %d HP"%[hero,b[28]]
	if not actor.visible or actor.position.distance_to(p)>6:
		actor.position=p
		actor.rotation.y=a.heading
	if b[23]&1 and not a.dash: actor.dash(actor.global_basis.z,.3)
	a.dash=(b[23]&1)!=0
	actor.dynamics.tuck=1. if b[23]&2 else 0.

# Only the host assembles roster frames. Replace the sender field with the
# transport identity so a guest cannot impersonate a different traveller.
func read_frame(sender,data):
	if hosting:
		if not valid(data): return
		data.encode_u32(24,sender)
		roster[sender]=data
		accept(sender,data)
		return
	if sender!=1 or data.size()%SIZE or data.size()>4*SIZE or data.is_empty(): return
	var seen={}
	for index in range(0,data.size(),SIZE):
		var b=data.slice(index,index+SIZE)
		if not valid(b): return
		var id=b.decode_u32(24)
		if id!=net.get_unique_id(): seen[id]=b
	if seen.size()>3 or not seen.has(1): return
	for id in allies.keys():
		if not seen.has(id): remove_ally(id)
	for id in seen: accept(id,seen[id])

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
		if links.has(sender): read_frame(sender,data)
	if links.is_empty(): return
	pulse-=dt
	if pulse<=0:
		pulse=.05
		var packet=snapshot()
		if hosting:
			for b in roster.values(): packet.append_array(b)
		net.set_target_peer(0 if hosting else 1)
		net.transfer_mode=MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
		net.put_packet(packet)
	for a in allies.values():
		var actor=a.avatar
		if not actor: continue
		actor.visible=a.zone==area() and a.zone!=99 and a.destination.distance_to(game.player.position)>.55
		if actor.visible:
			actor.position=actor.position.lerp(a.destination,1.-exp(-15.*dt))
			actor.rotation.y=lerp_angle(actor.rotation.y,a.heading,1.-exp(-17.*dt))
			actor.locomotion(a.speed,dt)
