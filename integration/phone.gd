extends CanvasLayer
# Same virtual 1280 x 720 coordinates on both routes. No keyboard state is injected.
static func enabled():
	return OS.has_feature("android") or "--phone" in OS.get_cmdline_user_args()

var game
var journey := false
var overlay := Control.new()
var stick := -1
var look := -1
var base := Vector2(170,536)
var knob := Vector2.ZERO
var down := {}
var options := false
var previous := ""
var buttons := []
var font := ThemeDB.fallback_font
var panel := StyleBoxFlat.new()
var active := StyleBoxFlat.new()

func _ready():
	game=get_parent()
	name="Phone"
	journey=game.has_method("start_duel")
	layer=40
	process_mode=Node.PROCESS_MODE_ALWAYS
	if not journey:
		game.status_line.hide()
		var i=0
		for b in game.menu.get_children():
			if b is Button:
				b.text=["Road trials","Open world","Art","Map","Exit"][i]
				b.position.y=[329,397,465,465,465][i]
				b.size.y=59 if i<2 else 45
				b.add_theme_font_size_override("font_size",24 if i<2 else 19)
				i+=1
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(paint)
	for style in [panel,active]:
		style.set_corner_radius_all(12)
		style.set_border_width_all(2)
		style.border_color=Color("e5c193bf")
	panel.bg_color=Color("161221df")
	active.bg_color=Color("e7bb77")
	refresh()

func screen():
	if options: return "options"
	if journey:
		if game.fight: return "duel"
		if game.panel.visible: return "map"
		if game.journal: return "pack"
		if is_instance_valid(game.focus): return "talk"
		return "explore"
	return "book" if game.gallery else game.state

func box(title,action,x,y,w=132,h=62):
	buttons.append([title,action,Rect2(x,y,w,h),false])

func circle(title,action,x,y,r):
	buttons.append([title,action,Rect2(x-r,y-r,r*2,r*2),true])

func refresh():
	var mode=screen()
	if previous==mode: return
	previous=mode
	clear_touches()
	buttons.clear()
	overlay.queue_redraw()
	match mode:
		"title":
			# The title already has art and button styling.
			var index=0
			for button in game.menu.get_children():
				if button is Button:
					buttons.append([button.text,[KEY_ENTER,KEY_J,KEY_G,KEY_M,KEY_ESCAPE][index],button.get_global_rect(),false])
					index+=1
		"book":
			box("Previous",KEY_LEFT,38,320)
			box("Next",KEY_RIGHT,1110,320)
			box("Close",KEY_ESCAPE,1110,32)
		"map":
			box("Close",KEY_M,1100,25)
			for i in 9: box(str(i+1),KEY_1+i,124+i*116,622,100,68)
		"pack":
			box("Brew",KEY_C,310,540,146)
			box("Drink",KEY_H,480,540,146)
			box("Equip",KEY_I,650,540,146)
			box("Close",KEY_J,820,540,146)
		"talk":
			box("Choice 1",KEY_1,425,528,185,78)
			box("Choice 2",KEY_2,643,528,185,78)
			box("Close","dismiss",1080,36)
		"options":
			box("Resume","resume",335,171,610,69)
			box("Weather",KEY_F4,335,257,194)
			box("Film",KEY_F10,543,257,194)
			box("Graphics",KEY_F2,751,257,194)
			box("Sound",KEY_F3,335,333,194)
			box("Motion",KEY_F6,543,333,194)
			box("Recenter",KEY_V if journey else KEY_C,751,333,194)
			if journey and not game.fight:
				box("Save",KEY_F5,335,409,194)
				box("Load",KEY_F9,543,409,194)
				box("Shrine",KEY_R,751,409,194)
			box("Retreat" if journey and game.fight else "Title screen","leave",335,490,610)
		"won","lost","paused":
			box("Resume" if mode=="paused" else "Restart",KEY_ENTER,466,380,348,80)
			box("Title screen","leave",466,478,348)
		"play","explore","duel":
			box("Menu","options",1118,30,124)
			box("Wind",KEY_T,982,30,124)
			if mode!="duel":
				box("Hero","hero",846,30,124)
				box("Map",KEY_M,710 if journey else 1118,30 if journey else 108,124)
			else:
				box("Lock",KEY_L,846,30,124)
			if mode=="explore":
				box("Pack",KEY_J,1118,108,124)
				circle("Interact",KEY_E,1131,540,82)
				circle("Dash",KEY_SPACE,958,590,60)
			else:
				circle("Slash","slash",1132,550,80)
				circle("Guard" if journey else "Parry",KEY_F,969,601,60)
				circle("Dash",KEY_SPACE,1173,386,56)
				circle("Art",KEY_Q,1010,445,54)
				circle("Ult",KEY_R,866,481,52)
				if journey:
					circle("Heavy","heavy",1051,317,55)
					circle("Counter",KEY_C,829,615,59)
				else:
					circle("Talk",KEY_E,829,615,51)

func text_at(label,at,size=22,color=Color("fff1d2")):
	var width=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	overlay.draw_string(font,at+Vector2(-width*.5,size*.33),label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func paint():
	if previous=="title": return
	if previous=="options":
		overlay.draw_rect(Rect2(0,0,1280,720),Color("0b0a14df"))
		var gfx=game.gfx if journey else game.visuals.gfx
		var info=gfx.climate.LOOKS[gfx.climate.mode]+"   /   "+["Performance","Balanced"][mini(1,gfx.quality)]
		text_at(info,Vector2(640,122),26)
		if journey and not game.fight: text_at("Save before returning to the title screen.",Vector2(640,598),19)
	if previous in ["play","explore","duel"]:
		overlay.draw_circle(base,105,Color("12121d69"))
		overlay.draw_arc(base,105,0,TAU,64,Color("ffdfabbb"),3,true)
		overlay.draw_circle(base+knob,42,Color("efcc96ce"))
		text_at("Sprint" if game.pad.sprint else "Move",base+knob,18,Color("251a22"))
	for b in buttons:
		var hit=down.values().has(b[1])
		var rc:Rect2=b[2]
		var center=rc.get_center()
		if b[3]:
			overlay.draw_circle(center,rc.size.x*.5,Color("f4c481ef") if hit else Color("12121db0"))
			overlay.draw_arc(center,rc.size.x*.5,0,TAU,48,Color("f3d19bcc"),2.6,true)
		else:
			overlay.draw_style_box(active if hit or str(b[1])=="resume" else panel,rc)
		text_at(b[0],center,24 if str(b[1])=="slash" else 21,Color("231826") if hit or str(b[1])=="resume" else Color("ffedce"))

func send(code,pressed=true):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	game._input(e)

func activate(action):
	match action:
		"options","resume":
			options=not options
			get_tree().paused=options
		"leave":
			options=false
			get_tree().paused=false
			if journey: send(KEY_ESCAPE)
			else: get_tree().reload_current_scene()
		"dismiss": game.focus=null
		"hero": send(KEY_1+((game.selected if journey else game.chosen)+1)%8)
		"slash","heavy":
			var click=InputEventMouseButton.new()
			click.pressed=true
			click.button_index=1 if action=="slash" else 2
			game._input(click)
		_:
			send(action)
			if options and action in [KEY_F5,KEY_F9,KEY_R,KEY_V,KEY_C]:
				options=false
				get_tree().paused=false
	overlay.queue_redraw()

func reset_stick():
	stick=-1
	base=Vector2(170,536)
	knob=Vector2.ZERO
	game.pad.move=Vector2.ZERO
	game.pad.sprint=false

func clear_touches():
	if down.values().has(KEY_F) and journey and game.fight: send(KEY_F,false)
	down.clear()
	look=-1
	reset_stick()
	overlay.queue_redraw()

func _input(event):
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return
	get_viewport().set_input_as_handled()
	refresh()
	var id=event.index
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			if id==stick: reset_stick()
			if id==look: look=-1
			if down.get(id) is int and down[id]==KEY_F: send(KEY_F,false)
			down.erase(id)
			overlay.queue_redraw()
			return
		for b in buttons:
			var area:Rect2=b[2]
			if not area.has_point(event.position): continue
			if b[3] and event.position.distance_to(area.get_center())>area.size.x*.54: continue
			if not down.values().has(b[1]):
				down[id]=b[1]
				activate(b[1])
			return
		if previous not in ["play","explore","duel"]: return
		if event.position.x<510 and stick<0:
			stick=id
			base=event.position.clamp(Vector2(110,115),Vector2(462,604))
			overlay.queue_redraw()
		elif look<0: look=id
	elif id==stick:
		knob=(event.position-base).limit_length(105.)
		game.pad.move=knob/105.
		game.pad.sprint=knob.length()>91.
		overlay.queue_redraw()
	elif id==look:
		if not journey or not game.fight or not game.hero.target:
			game.yaw=wrapf(game.yaw-event.relative.x*.004,-PI,PI)
		game.pitch=clampf(game.pitch+event.relative.y*.0035,.065,.65)

func _process(_dt):
	refresh()

func _notification(what):
	if not is_node_ready() or not is_inside_tree(): return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		clear_touches()
		if screen() in ["play","duel","explore"]: activate("options")
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		match screen():
			"title": get_tree().quit()
			"options": activate("resume")
			"pack": send(KEY_J)
			"map": send(KEY_M)
			"talk": game.focus=null
			"book": send(KEY_ESCAPE)
			"won","lost","paused": activate("leave")
			_: activate("options")
