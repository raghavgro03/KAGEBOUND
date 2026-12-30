extends RefCounted
## Civilian districts. Construct before baking navigation so counters and keeps
## are solid yet the crossroads, bridge and castle thoroughfare stay passable.
const Art=preload("res://world/realm_mesh.gd")
const Wildlife=preload("res://world/realm_fauna.gd")
const TIMBER="694037"
const BRASS="efb75d"
const IVORY="f3deaf"
const TILE="293248"
const SILK=["ab3430","23665f","594984"]

static func populate(tile):
	var town=Marker3D.new()
	town.name="Crownlands"
	tile.add_child(town)
	var names=["Kiri","Nori","Mira","Chiyo","Sumi","Rika","Tama","Fuyu","Saya"]
	var guards=["Ryo","Isao","En","Kei","Kaito","Jun","Taro","Zen","Nao"]
	tile.villager("scout",guards[tile.index]+" • Trail scout",2.6,-19)
	tile.points.back().set_meta("patrol",true)
	tile.villager("healer",names[tile.index]+" • Field medic",-2.7,-8.7)
	if tile.index not in [6,7,8]: Wildlife.soar(town,.65+tile.index*.83)
	match tile.index:
		8:
			castle(tile,town)
			market(tile,town,-4.87,-3.55,0,0,"Aster • Orchard elf")
			market(tile,town,4.87,-3.55,0,1,"Mei • Glass seller",false)
			market(tile,town,-5.3,10.1,PI,2,"Fael • Elven trader")
			garland(town,4.85,-3.4)
			Wildlife.graze(town,Vector3(-3.6,0,17),Vector2(1.14,2.73),false,.2)
			Wildlife.graze(town,Vector3(5.8,0,9.3),Vector2(2,2.15),false,2.4)
			Wildlife.graze(town,Vector3(2.97,0,-6.92),Vector2(1.35,1.17),true,3.2)
			Wildlife.soar(town,0.)
		1:
			market(tile,town,17,5.7,PI,1,"Ilse • Elven herbalist")
			market(tile,town,8.8,6.1,PI,0,"Rui • River produce",false)
			tile.house(14,19,PI)
			tile.house(21,19,PI)
			Wildlife.graze(town,Vector3(5.3,0,14.8),Vector2(2.7,3.9),false,1.3)
			Wildlife.graze(town,Vector3(12,0,14.49),Vector2(2.73,.79),false,5.)
		4:
			market(tile,town,-6,5.55,PI,2,"Vale • Elven clothier")
			market(tile,town,5.2,8.8,PI,0,"Aki • Grocer",false)
			garland(town,5.5,6.)
			tile.house(-20,16,PI*.5)
			tile.house(20,16,-PI*.5)
			Wildlife.graze(town,Vector3(5.9,0,16),Vector2(2.3,3.9),false,4.)
			Wildlife.graze(town,Vector3(-5.4,0,14),Vector2(2.,3.),false,1.1)
		5:
			market(tile,town,-6,6,PI,1,"Aela • Elven apothecary")
			tile.house(-14,8,PI*.5)
			tile.house(-14,16,PI*.5)
			tile.house(-21,12,PI*.5)
			tile.villager("healer","Lume • Elven healer",-10,11)
			tile.points.back().set_meta("elf",true)
			Wildlife.graze(town,Vector3(6.3,0,9.8),Vector2(2.1,6.),true,2.)
			Wildlife.graze(town,Vector3(-10.,0,-8),Vector2(2.14,3.),true,4.)
		7:
			market(tile,town,8,5.65,PI,2,"Vey • Court supplier")
			Wildlife.soar(town,2.1)
		6:
			Wildlife.soar(town,4.8)
			Wildlife.graze(town,Vector3(9,0,10),Vector2(5.,4.5),true,4.)
		_:
			for s in [-1,1]:
				Wildlife.graze(town,Vector3((8.55 if tile.index==0 else 6.9)*s,0,9.4),Vector2(1.33 if tile.index==0 else 2.6,5.35),true,2.*s)

static func market(tile,parent,x,z,yaw,style,title,elf=true):
	var key="Canopy"+str(style)
	if not Art.cache.has(key): stall(key,style)
	Art.put(parent,key,Vector3(x,0,z),yaw)
	tile.solid(Vector3(x,.58,z),Vector3(3.5,1.16,1.65))
	tile.villager("merchant",title,x,z+1.35*cos(yaw))
	var vendor=tile.points.back()
	vendor.set_meta("stationary",true)
	# A counter attendant stays in front of the canopy even during meal hours.
	vendor.remove_meta("home")
	var signboard=vendor.get_child(0)
	signboard.position=Vector3(0,2.21,.39*cos(yaw))
	signboard.visibility_range_end=8.
	signboard.pixel_size=.0069
	vendor.set_meta("elf",elf)

static func stall(key,style):
	var m=Art.new()
	var dye=SILK[style]
	for x in [-1.7,1.7]:
		for z in [-.82,.85]:
			m.stem(Vector3(x,0,z),Vector3(x,2.77,z),.09,.075,TIMBER)
			m.stem(Vector3(x,2.18,z),Vector3(x*.72,2.65,z),.052,.048,"a36b40")
			m.stem(Vector3(x,.08,z),Vector3(x,.33,z),.14,.13,BRASS)
		m.oval(Vector3(x,2.08,1.09),Vector3(.16,.244,.16),"ffab51")
		for y in [1.86,2.3]: m.box(Vector3(x,y,1.09),Vector3(.2,.06,.2),TILE)
	m.box(Vector3(0,.48,.38),Vector3(3.4,.9,.85),TIMBER)
	for i in 15:
		m.box(Vector3((i-7)*.225,.47,.82),Vector3(.21,.8,.06),"bf7b45" if i%2 else "a9623c")
	for y in [.17,.83,2.64]:
		m.box(Vector3(0,y,.86),Vector3(3.62,.11,.12),TIMBER)
	m.box(Vector3(0,.96,.44),Vector3(3.61,.094,1.06),"e3ad6e")
	m.box(Vector3(0,1.28,-.65),Vector3(3.51,.093,.32),TIMBER)
	for i in 12:
		var x=-2.+i/3.
		var cloth=dye if i%2==0 else IVORY
		for sign_z in [-1,1]:
			for j in 4:
				var a=j*.25
				var b=a+.25
				var p=Vector3(x,3.4-.78*sqrt(a),1.3*a*sign_z)
				var q=Vector3(x,3.4-.78*sqrt(b),1.3*b*sign_z)
				m.quad(p,p+Vector3.RIGHT/3.,q+Vector3.RIGHT/3.,q,cloth)
		var hem=Vector3(x,2.62,1.3)
		m.quad(hem,hem+Vector3.RIGHT/3.,hem+Vector3(.333,-.2,.04),hem+Vector3(0,-.2,.04),cloth)
		m.triangle(hem+Vector3(0,-.2,.04),hem+Vector3(.333,-.2,.04),hem+Vector3(.166,-.3,.06),cloth)
	for i in 7:
		var p=Vector3((i-3)*.43,1.35,-.66)
		var tint=[BRASS,dye,IVORY][i%3]
		m.oval(p+Vector3.UP*.17,Vector3(.165,.2,.165),tint,8,4)
		m.stem(p+Vector3.UP*.26,p+Vector3.UP*.44,.086,.068,tint)
	for i in 4:
		var x=(i-1.5)*.79
		m.box(Vector3(x,1.07,.49),Vector3(.735,.15,.76),"955a38")
		m.box(Vector3(x,1.09,.86),Vector3(.73,.1,.06),BRASS)
		for j in 3:
			var p=Vector3(x+(j-1)*.21,1.205,.53)
			match style:
				0:
					for k in 3:
						var fruit=p+Vector3(0,.03*sin(i+j+k),.22*(k-1))
						m.oval(fruit,Vector3.ONE*.137,["d84325","ffb631","89b049","973c64"][i],6,4)
						m.triangle(fruit+Vector3(.03,.16,0),fruit+Vector3(0,.12,0),fruit+Vector3(.13,.18,.06),"599051")
				1:
					m.oval(p+Vector3.UP*.052,Vector3(.107,.165,.11),["66e1d6","a97bd1","f8bd58","3e9e9e"][i],8,4)
					m.stem(p+Vector3.UP*.15,p+Vector3.UP*.31,.055,.046,BRASS)
				2:
					m.stem(p-Vector3.BACK*.34,p+Vector3.BACK*.34,.115,.115,[IVORY,dye,BRASS][(i+j)%3])
					m.stem(p+Vector3.BACK*.19,p+Vector3.BACK*.235,.12,.12,"a34335")
	m.finish(key)

static func garland(parent,span,z):
	var key="Streamers"
	if not Art.cache.has(key):
		var m=Art.new()
		for j in 20:
			var a=j*.5-5
			var p=Vector3(a,3.9+.031*a*a,0)
			var q=Vector3(a+.5,3.9+.031*pow(a+.5,2),0)
			m.stem(p,q,.018,.018,TIMBER,4)
			m.triangle(p,q,p.lerp(q,.5)+Vector3(0,-.46,.1),[IVORY,BRASS,SILK[0],SILK[1]][j%4])
		for x in [-5,5]:
			m.stem(Vector3(x,0,0),Vector3(x,4.86,0),.061,.048,TIMBER)
			m.oval(Vector3(x,4.91,0),Vector3.ONE*.106,BRASS,6,4)
		m.finish(key)
	Art.put(parent,key,Vector3(0,0,z)).scale.x=span/5.

static func castle(tile,parent):
	var key="Dawnkeep"
	if not Art.cache.has(key):
		var m=Art.new()
		for side in [-1,1]:
			fortress_tower(m,Vector3(side*9.,0,0),3.46,13.9)
			fortress_tower(m,Vector3(side*5.25,0,-4.8),2.34,17.3)
			fortress_tower(m,Vector3(side*11.3,0,-4.7),1.9,10.6)
			m.box(Vector3(side*5.08,3.,0),Vector3(2.63,6.,4.3),"a59c92")
			for i in 8:
				var a=PI*i/16.
				var b=PI*(i+1)/16.
				var p=Vector3(side*3.82*cos(a),4.54+sin(a)*3.,2.14)
				var q=Vector3(side*3.82*cos(b),4.54+sin(b)*3.,2.14)
				m.quad(p,q,Vector3(q.x,8,2.14),Vector3(p.x,8,2.14),"d6c8ae")
				m.quad(p,q,q-Vector3.BACK*4.3,p-Vector3.BACK*4.3,"786d69")
				m.stem(p,q,.21,.21,"e5d8be",6)
			for k in 3:
				var x=(4.05+k*.52)*side
				m.box(Vector3(x,3.55,2.21),Vector3(.24,7.1,.3),"c9b69e")
			pennant(m,Vector3(side*5.1,8.2,2.5),1.06,4.)
		m.box(Vector3(0,9.,0),Vector3(14,2.5,4.8),"c7b9a6")
		for y in [7.96,10.18]:
			m.box(Vector3(0,y,0),Vector3(14.5,.28,5.2),TILE)
		for i in range(-8,9):
			m.box(Vector3(i*.8,10.56,2.24),Vector3(.51,.62,.58),"e0d4b9")
			m.box(Vector3(i*.8,9.,2.43),Vector3(.31,1.18,.09),TILE)
			m.box(Vector3(i*.8,9.,2.5),Vector3(.16,.86,.06),BRASS)
		m.box(Vector3(0,12.,-2.),Vector3(7.,4.2,5.6),"ede2cd")
		for i in 6:
			m.box(Vector3(i*1.06-2.65,12,.84),Vector3(.49,2.44,.14),TILE)
			m.box(Vector3(i*1.06-2.65,12,.93),Vector3(.26,2.,.08),"f8c675")
		m.stem(Vector3(0,14,-2),Vector3(0,18.6,-2),6,.03,TILE,4)
		m.stem(Vector3(0,18,-2),Vector3(0,20.2,-2),.24,.035,BRASS)
		m.oval(Vector3(0,18.47,-2),Vector3.ONE*.45,BRASS)
		# A gilt wheel above the vault and a pair of carriage lamps.
		var wheel=Vector3(0,9.,2.72)
		m.stem(wheel,wheel+Vector3.BACK*.14,1.175,1.175,TILE,24)
		m.stem(wheel+Vector3.BACK*.14,wheel+Vector3.BACK*.28,.47,.392,BRASS,16)
		for i in 16:
			var a=i*TAU/16.
			var d=Vector3(sin(a),cos(a),0)
			var cross=Vector3(cos(a),-sin(a),0)
			var root=wheel+d*.54+Vector3.BACK*.18
			m.triangle(root-cross*.092,root+cross*.092,root+d*(.57 if i%2==0 else .33),BRASS)
		for side in [-1,1]:
			var pivot=Vector3(4.12*side,3.48,2.71)
			m.stem(pivot+Vector3.FORWARD*.62,pivot+Vector3.BACK*.41,.081,.081,TILE)
			m.oval(pivot+Vector3(0,-.59,.31),Vector3(.283,.498,.283),"ffb049",9,6)
			for rise in [-1.,-.15]:
				m.box(pivot+Vector3(0,rise,.31),Vector3(.49,.126,.49),TILE)
		m.finish(key)
	Art.put(parent,key,Vector3(0,0,-30.),0,96.)
	for s in [-1,1]:
		tile.solid(Vector3(8.5*s,5,-30.),Vector3(9.3,10,6.2))
		tile.solid(Vector3(8.1*s,5,-34.6),Vector3(10,10,4.8))
	var gate=tile.marker("place","Dawnkeep • Royal gate",Vector3(0,0,-27.4))
	gate.get_child(0).position.y=5.15
	for side in [-1,1]:
		var lamp=OmniLight3D.new()
		lamp.position=Vector3(side*4.12,2.86,-26.7)
		lamp.light_color=Color("ffad58")
		lamp.light_energy=2.4
		lamp.omni_range=6.5
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=16.
		parent.add_child(lamp)

static func pennant(m,p,w,h):
	m.box(p,Vector3(w*1.2,.11,.12),BRASS)
	m.box(p-Vector3.UP*(h*.5),Vector3(w,h,.06),SILK[0])
	var q=p+Vector3.BACK*.05
	var seal=q-Vector3.UP*h*.35
	m.quad(seal+Vector3.UP*w*.68,seal+Vector3.RIGHT*w*.36,seal-Vector3.UP*w*.68,seal-Vector3.RIGHT*w*.36,BRASS)
	for side in [-1,1]:
		m.box(q+Vector3(side*w*.43,-h*.5,0),Vector3(.06,h,.067),BRASS)
		m.triangle(q+Vector3(0,-h,0),q+Vector3(side*w*.5,-h,0),q+Vector3(side*w*.5,-h-w*.73,0),SILK[0])

static func fortress_tower(m,p,r,h):
	var top=p+Vector3.UP*h
	m.stem(p,top,r,r*.81,"b9ad9e",12)
	# Stepped granite courses on the battered lower wall.
	for course in 6:
		var low=p+Vector3.UP*h*course*.04
		var radius=r*(1.02-course*.0076)
		m.stem(low,low+Vector3.UP*h*.038,radius,radius-.018,["766f72","837973","8f8480"][course%3],12)
	for level in [0.,.24,.51,.84,1.]:
		var rise=Vector3.UP*h*level+p
		var rim=r*(1.09-level*.19)
		m.stem(rise,rise+Vector3.UP*.29,rim+.13,rim,TILE if level==1. else "e1d3bd",12)
	for i in 12:
		var d=Vector3(sin((i+.5)*TAU/12),0,cos((i+.5)*TAU/12))
		for k in [.32,.66,.91]:
			var base=p+Vector3.UP*h*k+d*r*(1.-.19*k)*.96
			m.stem(base-Vector3.UP*.65,base+Vector3.UP*.65,.29,.21,TILE,5)
			m.stem(base+d*.11-Vector3.UP*.52,base+d*.11+Vector3.UP*.52,.23,.132,"ffcd75",5)
		m.stem(top+d*r*.77,top+d*r*.77+Vector3.UP*.73,.35,.3,IVORY,5)
	var spire=top+Vector3.UP*r*2.14
	m.stem(top+Vector3.UP*.28,spire,r*.97,.01,TILE,12)
	m.stem(top+Vector3.UP*.28,top+Vector3.UP*.48,r*1.02,r*.97,BRASS,12)
	m.stem(spire-Vector3.UP*.5,spire+Vector3.UP*1.65,.12,.037,BRASS)
	m.oval(spire,Vector3.ONE*.27,BRASS,8,5)
	m.triangle(spire+Vector3.UP*1.49,spire+Vector3.UP*.56,spire+Vector3(1.82,1.14,.44),SILK[0])
	pennant(m,top+Vector3(0,-.5,.88*r),r*.52,h*.31)
