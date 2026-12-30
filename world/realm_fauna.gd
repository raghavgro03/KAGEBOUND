extends Node3D
## All fauna are passive. Legs are independent shoulder + knee chains. The
## outer wing and tail sections inherit the preceding joint's transform.
const Art=preload("res://world/realm_mesh.gd")
const GOLD="e8b968"
const HOOF="392e32"
const BONE="edd3a3"
const SEA="245165"
const FIN="4cb5af"

var start:Vector3
var radii:Vector2
var phase:=0.
var clock:=0.
var stride:=0.
var deer:=false
var flying:=false
var body:MeshInstance3D
var head:MeshInstance3D
var tail:MeshInstance3D
var links:Array[MeshInstance3D]=[]
var legs:Array[MeshInstance3D]=[]
var shins:Array[MeshInstance3D]=[]
var arms:Array[MeshInstance3D]=[]
var sails:Array[MeshInstance3D]=[]

static func graze(parent,pos:Vector3,extent:Vector2,is_deer:bool,seed_angle:float):
	var animal=new()
	animal.name="Hart" if is_deer else "Ox"
	parent.add_child(animal,true)
	animal.start=pos
	animal.radii=extent
	animal.deer=is_deer
	animal.phase=seed_angle
	animal.clock=seed_angle
	animal.make_grazer()
	animal._process(.0)

static func soar(parent,seed_angle:float):
	var dragon=new()
	dragon.name="CloudSerpent"
	parent.add_child(dragon)
	dragon.phase=seed_angle
	dragon.clock=seed_angle
	dragon.flying=true
	dragon.make_dragon()
	dragon._process(.0)

func make_grazer():
	var prefix="Hart" if deer else "Ox"
	var hide="a45c35" if deer else "5b3831"
	var milk="fee2b0"
	var girth=.274 if deer else .48
	var upper=.39 if deer else .365
	if not Art.cache.has(prefix):
		var m=Art.new()
		m.oval(Vector3.ZERO,Vector3(girth,girth*.98,.85),hide,14,9)
		m.oval(Vector3(0,.026,-.5),Vector3(girth*.95,girth*.94,.44),hide,12,7)
		m.oval(Vector3(0,.05,.43),Vector3(girth,girth*1.08,.42),hide,12,7)
		m.oval(Vector3(0,-girth*.5,0),Vector3(girth*.79,.5*girth,.72),milk)
		if deer:
			for s in [-1,1]:
				for i in 6:
					m.oval(Vector3(.235*s,.135+.028*sin(i*2.),i*.12-.48),Vector3(.03,.035,.035),milk,5,3)
		else:
			for s in [-1,1]:
				m.oval(Vector3(s*.34,.05,.23),Vector3(.14,.37,.25),milk)
				m.oval(Vector3(s*.33,-.01,-.4),Vector3(.145,.22,.15),milk)
			m.oval(Vector3(0,.318,.37),Vector3(.323,.245,.36),hide)
		m.finish(prefix)
		m=Art.new()
		var skull=Vector3(0,.58,.51) if deer else Vector3(0,.135,.61)
		m.stem(Vector3.ZERO,skull,girth*.83,girth*.53,hide,10)
		m.oval(skull,Vector3(.178,.2,.248) if deer else Vector3(.273,.3,.311),hide)
		var nose=skull+Vector3(0,-.121,.27 if deer else .31)
		m.stem(skull,nose,.174 if deer else .219,.12 if deer else .177,milk)
		m.oval(nose,Vector3(.133,.098,.125) if deer else Vector3(.19,.146,.137),HOOF if deer else "c48975")
		for s in [-1,1]:
			m.oval(nose+Vector3(.083*s,.025,.112),Vector3(.026,.033,.021),HOOF,6,4)
			var eye=skull+Vector3(s*(.15 if deer else .235),.061,.134)
			m.oval(eye,Vector3(.035,.045,.051),"171724",7,4)
			m.oval(eye+Vector3(s*.018,.012,.032),Vector3.ONE*.013,Color.WHITE,5,3)
			var horn=skull+Vector3(s*.124,.161,.00)
			m.stem(horn,horn+Vector3(.26*s,.178 if deer else -.094,-.092),.054,.077,hide)
			m.stem(horn+Vector3(.26*s,.178 if deer else -.094,-.092),horn+Vector3(.34*s,.234 if deer else -.12,-.129),.077,0.,hide)
			if deer:
				var stem=horn+Vector3(s*.175,.313,-.103)
				var fork=stem+Vector3(s*.07,.263,-.195)
				m.stem(horn,stem,.044,.039,BONE)
				m.stem(stem,fork,.041,.022,BONE)
				m.stem(fork,fork+Vector3(s*.076,.196,.04),.024,0.,BONE)
				for i in 3:
					var twig=stem.lerp(fork,i*.41)
					m.stem(twig,twig+Vector3(-s*.082,.23,.164),.026,0.,BONE)
			else:
				var curve=horn+Vector3(s*.293,.131,.025)
				m.stem(horn,curve,.079,.045,BONE)
				m.stem(curve,curve+Vector3(s*.098,.185,.039),.047,.004,BONE)
		m.finish(prefix+"Head")
		m=Art.new()
		m.stem(Vector3.ZERO,Vector3.DOWN*upper,girth*.44,.072,hide,8)
		m.oval(Vector3.DOWN*upper,Vector3.ONE*.083,hide,7,4)
		m.finish(prefix+"Leg")
		m=Art.new()
		var end=Vector3(0,-.419,.013)
		m.stem(Vector3.ZERO,end,.069,.047,milk,7)
		m.stem(end,end+Vector3(0,-.107,.023),.067,.079,HOOF,7)
		m.finish(prefix+"Shin")
		m=Art.new()
		if deer:
			m.stem(Vector3.ZERO,Vector3(0,.062,-.259),.121,.017,milk)
		else:
			m.stem(Vector3.ZERO,Vector3(0,-.667,-.076),.035,.022,hide)
			m.oval(Vector3(0,-.723,-.082),Vector3(.064,.136,.064),HOOF,7,4)
		m.finish(prefix+"Tail")
	body=Art.put(self,prefix)
	head=Art.put(body,prefix+"Head",Vector3(0,.053,.547))
	tail=Art.put(body,prefix+"Tail",Vector3(0,.098,-.872))
	for s in [-1,1]:
		for front in [-1,1]:
			var limb=Art.put(body,prefix+"Leg",Vector3(s*girth*.54,-girth*.286,front*.515))
			legs.append(limb)
			shins.append(Art.put(limb,prefix+"Shin",Vector3.DOWN*upper))
	if deer: scale=Vector3.ONE*.9

func trot(dt):
	var step=smoothstep(-.84,.12,sin(clock*.54))
	var speed=(.86 if deer else .69)*step
	phase+=dt*speed/maxf(.6,Vector2(radii.x*cos(phase),radii.y*sin(phase)).length())
	stride+=speed*dt*6.55
	position=start+Vector3(radii.x*sin(phase),0,radii.y*cos(phase))
	rotation.y=atan2(radii.x*cos(phase),-radii.y*sin(phase))
	body.position.y=(.994 if deer else 1.027)+.016*step*cos(2.*stride)
	body.rotation.z=.031*step*sin(stride)
	head.rotation.x=(1.-step)*(1.59 if deer else 1.16)+.073*sin(clock*3.)
	head.rotation.y=.195*sin(clock*.95)
	tail.rotation.z=.38*sin(2.76*clock)*(.57+.4*cos(clock))
	for i in 4:
		var angle=stride+[0.,PI*.87,PI,PI*1.87][i]
		legs[i].rotation.x=.34*sin(angle)*step
		shins[i].rotation.x=-.47*maxf(cos(angle),0.)*step

func _process(dt):
	clock+=dt
	if flying: glide(dt)
	else: trot(dt)

func make_dragon():
	if not Art.cache.has("Wyrm"):
		var m=Art.new()
		m.oval(Vector3.ZERO,Vector3(.68,.68,2.05),SEA,14,8)
		m.oval(Vector3(0,-.249,.16),Vector3(.59,.51,1.76),GOLD,12,7)
		var neck=[Vector3(0,0,1.15),Vector3(0,.227,1.99),Vector3(0,.707,2.62),Vector3(0,.763,3.47)]
		for i in 3:
			m.stem(neck[i],neck[i+1],.505-.088*i,.423-.088*i,SEA,10)
		for i in 14:
			var p=Vector3(0,.47+sin(i*.19)*.21,i*.224-1.37)
			m.stem(p,p+Vector3(0,.463,-.3),.151,0.,FIN,6)
		for s in [-1,1]:
			for z in [-.87,1.09]:
				var hip=Vector3(.388*s,-.279,z)
				var toe=hip+Vector3(.501*s,-.821,-.57)
				m.stem(hip,toe,.243,.101,SEA)
				for j in 3:
					m.stem(toe,toe+Vector3((j-1)*.12,-.12,-.311),.061,0.,GOLD)
		m.finish("Wyrm")
		m=Art.new()
		m.oval(Vector3.ZERO,Vector3(.47,.38,.62),SEA)
		m.oval(Vector3(0,-.138,.522),Vector3(.376,.214,.58),FIN)
		m.oval(Vector3(0,-.295,.52),Vector3(.31,.091,.51),GOLD)
		for s in [-1,1]:
			m.stem(Vector3(.247*s,.177,-.126),Vector3(.752*s,.853,-1.05),.126,0.,GOLD)
			m.stem(Vector3(.27*s,-.07,0),Vector3(.971*s,.281,-.722),.195,0.,FIN)
			m.oval(Vector3(.372*s,.071,.324),Vector3(.102,.122,.131),"ffd453",8,4)
			m.stem(Vector3(.28*s,-.172,.871),Vector3(1.17*s,-.48,.1),.022,.008,BONE)
		m.finish("WyrmHead")
		m=Art.new()
		m.stem(Vector3.ZERO,Vector3(0,0,-1.),.467,.384,SEA,10)
		m.stem(Vector3(0,.36,-.36),Vector3(0,.826,-.67),.186,0.,FIN,6)
		m.finish("WyrmTail")
		for s in [-1,1]:
			for outer in [false,true]:
				m=Art.new()
				var edge=Vector3(3.5*s,.436,.934) if not outer else Vector3(3.5*s,.84,-1.25)
				var rim=[Vector3.ZERO,edge]
				if outer:
					rim.append_array([Vector3(2.3*s,.17,-1.2),Vector3(2.2*s,.222,-2.24),Vector3(1.2*s,.161,-1.98),Vector3(1.2*s,.15,-3.19),Vector3(.47*s,0,-2.88),Vector3(0,0,-3.56)])
				else:
					rim.append_array([edge+Vector3(0,0,-3.56),Vector3(2.06*s,-.024,-1.953),Vector3(1.51*s,-.061,-2.489),Vector3(0,-.153,-1.98)])
				var joint=rim[0] if outer else rim[1]
				for i in range(1,rim.size()-1):
					m.triangle(rim[0],rim[i],rim[i+1],"398a8b" if i%2 else "32697c")
				for i in rim.size():
					if i%2==1 or not outer and i==2:
						m.stem(joint if i!=1 else Vector3.ZERO,rim[i],.089 if i>1 else .157,.024 if i>1 else (.002 if outer else .087),GOLD if i>1 else SEA)
				m.finish(("Wingtip" if outer else "Wing")+str(s))
	body=Art.put(self,"Wyrm",Vector3.ZERO,0,91)
	head=Art.put(body,"WyrmHead",Vector3(0,.76,3.44),0,91)
	for s in [-1,1]:
		var wing=Art.put(body,"Wing"+str(s),Vector3(.38*s,.25,.47),0,91)
		arms.append(wing)
		sails.append(Art.put(wing,"Wingtip"+str(s),Vector3(3.5*s,.436,.934),0,91))
	var pivot=body
	for j in 10:
		var link=Art.put(pivot,"WyrmTail",Vector3(0,0,-1.53 if j==0 else -1.),0,91)
		link.scale=Vector3(.825,.825,1.)
		links.append(link)
		pivot=link

func glide(dt):
	phase+=dt*(.25+.055*cos(phase*2.))
	# Climb as the orbit passes the treeline on either side of town.
	position=Vector3(21*sin(phase),11.4+4.1*sin(phase)*sin(phase)+2.*sin(clock*.49),-4.-13.86*cos(phase))
	rotation.y=atan2(21*cos(phase),13.86*sin(phase))
	body.rotation.z=-.26-.15*cos(2.*phase)
	body.rotation.x=-.19*sin(2.*phase)-.16*cos(clock*.49)
	head.rotation.y=.16*sin(clock*.608)
	for i in 2:
		var beat=clock*2.67
		var flap=.15+.85*smoothstep(-.45,.25,cos(clock*.49))
		var side=2*i-1
		arms[i].rotation.z=side*(.108+.48*flap*sin(beat))
		sails[i].rotation.z=side*(-.132+.55*flap*sin(beat-1.331))
	for j in links.size():
		links[j].rotation.y=.118*sin(clock*1.7-j*.54)-.031
		links[j].rotation.x=.049*cos(clock*1.91-j*.48)
