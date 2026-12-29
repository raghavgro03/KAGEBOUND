extends Control
var has_save=false
var loading=false
var choices=[]
var help:Panel
var caption:Label

func label(parent,text,pos,size,color):
	var l=Label.new()
	l.text=text
	l.position=pos
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color(color))
	parent.add_child(l)
	return l

func style(color,accent):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(color)
	s.border_color=Color(accent)
	s.border_width_left=3
	s.content_margin_left=20
	return s

func _ready():
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if "--journey-test" in OS.get_cmdline_user_args() or "--journey-capture" in OS.get_cmdline_user_args():
		call_deferred("start",false)
		return
	var art=TextureRect.new()
	art.texture=preload("res://title.jpg")
	art.size=Vector2(1280,720)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(art)
	var menu=Panel.new()
	menu.position=Vector2(28,239)
	menu.size=Vector2(412,353)
	menu.add_theme_stylebox_override("panel",style("161923","dca858"))
	add_child(menu)
	caption=label(menu,"D A W N K E E P     /     OPEN WORLD",Vector2(28,21),17,"efc783")
	for f in DirAccess.get_files_at("user://"):
		if (f.begins_with("kage_world_") and f.ends_with(".json")) or f=="eclipse_progress.txt": has_save=true
	for i in 4:
		var b=Button.new()
		b.position=Vector2(25,62+67*i)
		b.size=Vector2(363,57)
		b.text=["Continue","New journey","How to play","Quit"][i]
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.disabled=i==0 and not has_save
		b.add_theme_font_size_override("font_size",23)
		for state in ["normal","disabled","hover","pressed","focus"]:
			var lit=state in ["hover","focus","pressed"]
			b.add_theme_stylebox_override(state,style("704432" if lit else "252835","ffd68e" if lit else "414255"))
		b.add_theme_color_override("font_color",Color("f5e5c4"))
		b.add_theme_color_override("font_focus_color",Color("ffdfaa"))
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(choose.bind(i))
		menu.add_child(b)
		choices.append(b)
	choices[0 if has_save else 1].grab_focus()
	help=Panel.new()
	add_child(help)
	help.position=Vector2(452,205)
	help.size=Vector2(790,445)
	help.add_theme_stylebox_override("panel",style("161923fa","dca858"))
	label(help,"The roads are safe",Vector2(32,23),32,"efc783")
	label(help,"Leave Hana in any direction. Trade with elves, collect supplies and bind\nshrines. Press E at a cave or a sealed door to enter a fight. Win the eight\nseals in order, starting in the Forest of Lost Souls.\n\nWASD   Move       Mouse   Look       Shift   Sprint       Alt   Walk    Space   Dash    X   Jump\nT   Guide wind       E   Interact       1–8   Heroes       J   Skills and inventory\nM   Travel map       F5   Save       F9   Restore       F2   Graphics       F4   Weather\n\nIn a chamber, use left and right click to strike, F to guard, C to counter,\nQ for your art and R for your ultimate. Esc retreats to the entrance.",Vector2(32,91),19,"f9ecd9")
	label(help,"Esc    Close guide",Vector2(32,385),18,"efc783")
	help.hide()

func choose(i):
	if i<2: start(i==0)
	elif i==2: help.visible=not help.visible
	else: get_tree().quit()

func start(resume):
	if loading: return
	loading=true
	if caption: caption.text="Opening Hana Village…"
	get_tree().set_meta("resume_realm",resume)
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://journey.tscn")

func _input(event):
	if not event is InputEventKey or not event.pressed or event.echo or loading: return
	match event.keycode:
		KEY_ESCAPE:
			if help.visible: help.hide()
			else: get_tree().quit()
		KEY_J: start(has_save)
		KEY_N: start(false)
