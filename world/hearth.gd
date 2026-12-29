extends Node3D
## Two peaceful rooms above the streamed tiles, with an unobstructed aisle.
const Art=preload("res://world/realm_mesh.gd")
const GOLD="e3a457"
const DARK="452b31"
const TIMBER="935436"
var home:Vector3
var palace=false

static func mark(tile):
	if tile.index!=8: return
	tile.marker("hall","Enter the royal hall",Vector3(0,0,-29))
	tile.marker("home","Enter the guesthouse",Vector3(7.6,0,7))

func furnish(royal,where):
	palace=royal
	home=where
	global_position=where+Vector3.UP*34.
	var key="HallRoom" if palace else "GuestRoom"
	if not Art.cache.has(key):
		var m=Art.new()
		var wall="373147" if palace else "c18857"
		var cloth="932c32" if palace else "476666"
		for i in 24:
			m.box(Vector3(i*.5-5.75,0,0),Vector3(.495,.09,16.),"916143" if i%3 else "865137")
		for s in [-1,1]:
			m.box(Vector3(6*s,3.8,0),Vector3(.22,7.6,16),wall)
			m.box(Vector3(0,3.8,8*s),Vector3(12,7.6,.22),wall)
			for i in 6:
				var z=i*2.8-7
				var p=Vector3(4.7*s,0,z)
				m.stem(p,p+Vector3.UP*7.5,.27,.24,DARK,12)
				for y in [.32,.58,4.7,4.89]:
					m.stem(p+Vector3.UP*y,p+Vector3.UP*(y+.08),.32,.32,GOLD)
				m.box(Vector3(0,5.,z),Vector3(12.,.27,.32),DARK)
				var q=Vector3(5.8*s,2.6,z)
				m.box(q,Vector3(.14,3.2,2.5),"f7d79b")
				for k in 9: m.box(q+Vector3(-.1*s,0,k*.3-1.2),Vector3(.068,3.2,.057),DARK)
				for k in 5: m.box(q+Vector3(-.1*s,k*.7-1.4,0),Vector3(.08,.06,2.5),DARK)
			m.box(Vector3(s*1.48,.077,0),Vector3(.09,.014,16),GOLD)
			for j in 4:
				var q=Vector3(s*3.97,.8,-5.9+j*3.95)
				m.stem(q-Vector3.UP*.8,q,.24,.18,DARK)
				m.oval(q+Vector3.UP*.36,Vector3(.33,.55,.33),"ffa854",10,6)
				m.stem(q+Vector3.UP*.93,q+Vector3.UP*1.18,.49,.01,DARK)
			for i in 3:
				m.box(Vector3(s*(2.25+i),3.35,-7.73),Vector3(.84,5.25,.12),cloth)
				m.box(Vector3(s*(2.25+i),1.,-7.64),Vector3(.84,.11,.07),GOLD)
		m.box(Vector3(0,.06,0),Vector3(3.2,.022,16),cloth)
		m.box(Vector3(0,7.46,0),Vector3(12,.22,16),DARK)
		m.box(Vector3(0,2.,7.78),Vector3(3.,4.,.29),TIMBER)
		if palace:
			for k in 3:
				m.box(Vector3(0,k*.22+.12,-6.1),Vector3(7.-k*.5,.23,3.8-.6*k),TIMBER)
			m.box(Vector3(0,1.,-6),Vector3(2,.67,1.6),GOLD)
			m.box(Vector3(0,1.38,-6),Vector3(1.89,.19,1.54),cloth)
			m.box(Vector3(0,2.4,-6.65),Vector3(2.14,3,.18),DARK)
			for x in range(-8,9):
				m.stem(Vector3(.12*x,1.3,-6.5),Vector3(.21*x,5.-.15*abs(x),-6.53),.053,.03,GOLD)
			m.oval(Vector3(0,3.43,-6.3),Vector3(.79,.76,.09),GOLD,18,8)
			for s in [-1,1]:
				m.box(Vector3(s*.95,1.45,-6),Vector3(.25,.89,1.7),DARK)
				m.oval(Vector3(s*.95,2.,-5.32),Vector3.ONE*.2,GOLD)
		else:
			m.box(Vector3(0,.26,-5.85),Vector3(3.5,.47,3.7),DARK)
			m.box(Vector3(0,.58,-5.85),Vector3(3.35,.28,3.58),"e4c390")
			m.box(Vector3(0,.79,-5.22),Vector3(3.31,.21,2.31),cloth)
			m.oval(Vector3(0,.83,-7.),Vector3(1.2,.21,.4),"fff2c8")
			for i in 5:
				m.box(Vector3(3.6,i*.58+.18,-7.2),Vector3(2.,.13,1),DARK)
				for k in 7:
					m.box(Vector3(2.8+k*.25,i*.58+.44,-7.25),Vector3(.21,.41,.6),[GOLD,cloth,TIMBER][(k+i)%3])
		m.finish(key)
	Art.put(self,key)
	for i in [-1,1]:
		var lamp=OmniLight3D.new()
		lamp.position=Vector3(0,3.,i*4.)
		lamp.omni_range=9.
		lamp.light_color=Color("ffce8e")
		lamp.light_energy=4.
		add_child(lamp)
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			var side=StaticBody3D.new()
			add_child(side)
			side.position=axis*i*(5.85 if axis.x else 7.85)+Vector3.UP*3
			var shape=CollisionShape3D.new()
			side.add_child(shape)
			shape.shape=BoxShape3D.new()
			shape.shape.size=Vector3(.2,7,16) if axis.x else Vector3(12,7,.2)

func prompt(pos):
	var z=pos.z-global_position.z
	if z>4.9: return "E    Return to Hana"
	if z> -1.6: return "Approach the throne" if palace else "Approach the bed"
	return "E    Offer 3 cedar and 2 crystals" if palace else "E    Rest until morning"

func use(game):
	var d=game.journey.data
	var z=game.player.position.z-global_position.z
	if z>4.9:
		game.leave_room()
	elif z<= -1.6:
		if not palace:
			d.hour=8.
			d.hp=100
			game.notify("Rested until morning. Health restored.")
		elif "charter" in d.taken:
			game.notify("You already hold the Crown charter.")
		elif d.timber>=3 and d.crystal>=2:
			d.timber-=3
			d.crystal-=2
			d.coins+=35
			d.taken.append("charter")
			game.notify("Crown charter earned. 35 coins."+game.journey.earn(90))
		else: game.notify("The crown needs three cedar wood and two sky crystals.")
