extends RefCounted

const Art = preload("res://world/realm_mesh.gd")
const CAVES = [0,2,3,6]
const TITLES = ["Raven hollow","Belfry door","Thorn grotto","Glass cavern","Silk workshop","Dream sanctuary","Gravity well","Eclipse vault"]
const GEMS = ["85ccff","ffb750","96ffaa","80eaff","ff916d","ef93fa","ffd45c","c29cff"]

static func outside(tile):
	var id=tile.index
	if id!=8:
		var cave=id in CAVES
		var point=tile.marker("entrance",TITLES[id],Vector3(0,0,-30.6))
		point.get_child(0).position.y=3.4
		var gate=Art.new()
		var tint=GEMS[id]
		gate.box(Vector3(0,1.9,-.8),Vector3(4.25,3.8,.45),"110f21")
		if cave:
			for i in 13:
				var a=PI*i/12.
				var p=Vector3(2.69*cos(a),3.76*sin(a),-.97)
				gate.oval(p,Vector3(1.33+.33*cos(3*a),1.5,1.46),["394053","454559","5c5664"][i%3],7,5)
			for s in [-1,1]:
				for i in 4:
					var p=Vector3(s*(1.5+.3*i),0,.35)
					gate.stem(p,p+Vector3(s*.26,.56+.45*sin(2*i)+.22*i,0),.17,0,tint,5)
		else:
			for s in [-1,1]:
				for i in 6: gate.box(Vector3(s*(.16+.32*i),1.83,-.53),Vector3(.3,3.66,.17),"653735")
				for y in [.28,1.9,3.45]:
					gate.box(Vector3(s*1.,y,-.41),Vector3(1.84,.14,.2),"292530")
					for x in [.3,1.6]: gate.oval(Vector3(s*x,y,-.29),Vector3.ONE*.081,"eeb966",7,4)
				gate.box(Vector3(s*2.1,2,-.54),Vector3(.32,4,.57),"a45432")
				gate.box(Vector3(s*.061,1.85,-.31),Vector3(.056,3.7,.1),tint)
			gate.box(Vector3(0,3.94,-.45),Vector3(5,.35,.9),"281e26")
		gate.finish("Entry"+str(id))
		Art.put(point,"Entry"+str(id))
		tile.solid(Vector3(0,1.9,-32.1),Vector3(5,3.8,.9))
		for side in [-1,1]:
			var lamp=OmniLight3D.new()
			lamp.position=Vector3(side*1.38,1.6,.25)
			lamp.light_color=Color(tint)
			lamp.light_energy=1.85
			lamp.omni_range=4.
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=14
			point.add_child(lamp)
	for kind in ["berry","crystal","timber"]:
		var p={"berry":Vector3(3.7,0,2.),"crystal":Vector3(-3.75,0,-13.),"timber":Vector3(-3.8,0,20.)}[kind]
		var item=tile.marker(kind,{"berry":"Sunberries","crystal":"Sky crystal","timber":"Cedar wood"}[kind],p)
		item.get_child(0).visibility_range_end=6
		item.get_child(0).position.y=1.15
		if not Art.cache.has(kind):
			var m=Art.new()
			for j in 5:
				var d=Vector3(cos(j*2.45),0,sin(j*2.45))
				var shoot=d*.34+Vector3.UP*(.43+j*.1)
				match kind:
					"crystal": m.stem(d*.15,shoot,.19,.01,"67eaf6",5)
					"berry":
						m.stem(Vector3.ZERO,shoot,.04,.025,"4a7240")
						m.oval(shoot*.55,Vector3(.23,.093,.19),"71a460",6,4)
						for k in 3: m.oval(shoot+Vector3(.08*k,-.07*k,0),Vector3.ONE*.09,"f35551",6,4)
					"timber":
						var v=Vector3(0,.12+j*.09,cos(j*2.3)*.23)
						m.stem(v-Vector3.RIGHT*.46,v+Vector3.RIGHT*.46,.11,.092,"774e37")
						m.stem(v+Vector3.RIGHT*.46,v+Vector3.RIGHT*.48,.079,.08,"e4ac76")
			m.finish(kind)
		Art.put(item,kind)

static func chamber(parent,id,pos):
	var root=Node3D.new()
	root.name="SealedChamber"
	parent.add_child(root)
	root.global_position=pos
	var tag="Chamber"+str(id)
	var cave=id in CAVES
	var tint=Color(GEMS[id])
	if not Art.cache.has(tag):
		var m=Art.new()
		m.stem(Vector3.DOWN*.6,Vector3.ZERO,13,13,"383545",48)
		m.stem(Vector3.UP*9.,Vector3.UP*10.,13,13,"252333",36)
		for i in 32:
			var a=TAU*i/32.
			var b=TAU*(i+1)/32.
			var d=Vector3(sin(a),0,cos(a))
			var e=Vector3(sin(b),0,cos(b))
			var p=d*10.8
			m.quad(p,e*10.8,e*10.8+Vector3.UP*10,p+Vector3.UP*10,"212132")
			if cave:
				m.oval(p+Vector3.UP*4,Vector3(1.65,6.1,1.66),["454155","38394f","25293b"][i%3],7,5)
				m.stem(d*8.,d*7.5+Vector3.UP*(1.8+sin(9*a)),.66,.015,tint.darkened(.26),5)
				m.stem(d*8.+Vector3.UP*9,d*8.+Vector3.UP*(6.7+sin(4*a)),.71,0,"5f5979",6)
			else:
				m.stem(d*9,d*9+Vector3.UP*9.,.41,.32,"8b4130",10)
				for h in [.18,2.,2.25,6.]:
					m.stem(d*9+Vector3.UP*h,d*9+Vector3.UP*(h+.13),.49,.49,"d58c47",10)
				m.quad(d*9+Vector3.UP*5,e*9+Vector3.UP*5,e*9+Vector3.UP*1.3,d*9+Vector3.UP*1.3,"49243a" if i%2 else "422a35")
			for r in [1.65,4.95,5.23,7.]:
				m.quad(d*r+Vector3.UP*.018,e*r+Vector3.UP*.018,e*(r+.066)+Vector3.UP*.018,d*(r+.066)+Vector3.UP*.018,tint)
			m.stem(d*5.08,d*5.08+Vector3.UP*.02,.093,.093,"f9d792",4)
		m.finish(tag)
	Art.put(root,tag)
	for i in 4:
		var a=TAU*i/4+.6
		var light=OmniLight3D.new()
		light.position=Vector3(sin(a)*5.,3.5,cos(a)*5.)
		light.light_color=tint if i%2 else Color("ffd7a8")
		light.light_energy=4.1
		light.omni_range=11.
		root.add_child(light)
	return root
