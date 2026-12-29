extends RefCounted

static func action(game, keycode, caption, pos, size, primary=false):
	var button = Button.new()
	button.position = pos
	button.size = size
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size",21 if primary else 16)
	for state in ["normal","hover","pressed"]:
		var fill = StyleBoxFlat.new()
		var active = state!="normal" or primary
		fill.bg_color = Color("ffe1a4" if state=="hover" else "eabc76") if active else Color("292335")
		fill.border_width_bottom = 1
		fill.border_color = Color("956849")
		button.add_theme_stylebox_override(state,fill)
		button.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("271828") if active else Color("ffe4b7"))
	button.pressed.connect(game.key.bind(keycode))
	game.menu.add_child(button)

static func build(game):
	var panel = ColorRect.new()
	panel.color = Color("191422")
	panel.position = Vector2(0,274)
	panel.size = Vector2(493,303)
	game.menu.add_child(panel)
	var gold = ColorRect.new()
	gold.color = Color("d99752")
	gold.size = Vector2(3,303)
	gold.position.x = 490
	panel.add_child(gold)
	var heading = game.label(36,293,"E C L I P S E   T R I A L S     /     %d  OF  8  SEALS"%game.stage,16)
	heading.reparent(game.menu)
	heading.add_theme_color_override("font_color",Color("efbf81"))
	action(game,KEY_ENTER,"Enter     Road trials",Vector2(36,333),Vector2(415,51),true)
	action(game,KEY_J,"J     Open world",Vector2(36,392),Vector2(415,51))
	for i in 3:
		action(game,[KEY_G,KEY_M,KEY_ESCAPE][i],["G    Art","M    Map","Esc    Exit"][i],Vector2(36+i*141,451),Vector2(133,38))
	var location = game.label(36,511,game.zones[game.stage]+"   /   "+game.names_list[game.stage],16)
	location.reparent(game.menu)
