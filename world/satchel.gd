extends CanvasLayer
## Keyboard field journal. Canvas coordinates are independent of 3D resolution.
const INK=Color("111723eb")
const GOLD=Color("f2c579")
const PAPER=Color("f8f0d9")
const MUTED=Color("b9c6c9")
const JADE=Color("78ded0")
var game
var page=Control.new()
var font=ThemeDB.fallback_font

func _ready():
	game=get_parent()
	layer=6
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.draw.connect(paint)
	if not game.Phone.enabled(): game.hud.hide()

func _process(_delta):
	if not game.Phone.enabled(): game.hud.hide()
	page.queue_redraw()

func ink(x,y,w,h,c=INK):
	page.draw_rect(Rect2(x,y,w,h),c)
func word(x,y,label,size=18,dye=PAPER):
	page.draw_string(font,Vector2(x,y),str(label),HORIZONTAL_ALIGNMENT_LEFT,-1,size,dye)
func rule(x,y,w):
	ink(x,y,w,1,Color("ae945a79"))
func gem(x,y,r,dye):
	page.draw_colored_polygon(PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)]),dye)
func centered(y,label,size=18,dye=PAPER):
	var w=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	word(640-w*.5,y,label,size,dye)
func paint():
	var j=game.journey
	var d=j.data
	if game.confirm_exit:
		ink(0,0,1280,720,Color("10151ad2"))
		ink(347,225,586,270)
		rule(373,239,534)
		centered(293,"Journey paused",31,GOLD)
		centered(340,"S    Save and return to title",21)
		centered(384,"Q    Leave without saving",19)
		centered(448,"Esc    Resume",18,JADE)
		return
	if game.journal and not game.fight:
		book(j,d)
		return
	if game.Phone.enabled(): return
	if game.room:
		ink(262,566,756,110)
		centered(598,game.room.prompt(game.player.position),21,GOLD)
		centered(630,game.note if game.timer>0 else "J    Pack     •     Esc    Return outside",17)
		centered(657,game.Hollow.TITLES[game.room.region]+"   /   Depths" if game.room.has_method("light_seal") else "Dawnkeep   /   Royal hall" if game.room.palace else "Hana   /   Guesthouse",15,JADE)
		return
	if game.panel.visible:
		ink(22,22,355,505)
		word(45,67,"WAY SHRINES",26,GOLD)
		word(45,102,"Travel to a bound shrine with 1–9.",16)
		for i in 9:
			var color=JADE if game.current(game.player.position)==i else (GOLD if i in d.visited else MUTED)
			gem(55,143+34*i,6,color)
			word(76,149+34*i,"%d    %s"%[i+1,game.NAMES[i]],17,color)
		word(45,466,"Gold   Bound     •     Jade   You",16)
		word(45,502,"M    Close map",17,GOLD)
		if game.timer>0: centered(680,game.note)
		return
	if game.fight:
		ink(24,22,370,82)
		var a=game.hero
		var b=game.enemy
		word(40,51,"%s     HP %d      Charge %d"%[a.id,a.hp,a.charge],19)
		ink(40,65,335,7,Color("51333a"))
		ink(40,65,335*a.hp/a.maximum,7,Color("ed8078"))
		ink(40,81,335*a.stamina*.01,5,JADE)
		ink(718,22,538,82)
		word(737,50,"%s   /   %s     %d HP"%[b.id,game.form,b.hp],19,GOLD)
		ink(737,62,499*b.hp/b.maximum,7,Color("fa7971"))
		word(737,92,b.move.capitalize() if b.move!="" else game.Hollow.TITLES[game.entrance_id],16)
		ink(108,647,1064,48)
		centered(678,"LMB / RMB   Strike      F   Guard      C   Counter      Space   Dash      Q   Art      R   Ultimate      L   Lock      Esc   Retreat",16)
		return
	var region=game.current(game.player.position)
	var facing=["N","NE","E","SE","S","SW","W","NW"][posmod(roundi(-game.yaw/(PI/4)),8)]
	ink(26,23,326,105)
	ink(26,23,3,105,GOLD)
	word(45,51,game.champion.ROSTER[game.selected]+"    /    Lv %d"%j.level(),20)
	word(232,50,"%d coins"%d.coins,17,GOLD)
	ink(45,65,283,7,Color("553e41"))
	ink(45,65,283*d.hp*.01,7,Color("eb8d7a"))
	ink(45,80,283*(1. if j.level()>=20 else (d.xp%60)/60.),3,JADE)
	word(45,111,"%s    %02d:00    %s"%[facing,int(d.hour),game.NAMES[region]],16)
	ink(889,23,365,86)
	word(909,52,"THE EIGHT SEALS    /    %d OF 8"%d.stage,15,GOLD)
	word(909,81,"Dawn restored" if d.stage==8 else "%s   •   %s"%[game.BOSSES[d.stage],game.NAMES[d.stage]],17)
	if j.points()>0:
		ink(26,133,245,32)
		word(43,155,"J    Learn a skill    +%d"%j.points(),16,JADE)
	var point=game.nearby()
	if point:
		var title=point.get_meta("title")
		if point.get_meta("kind")=="entrance":
			title=title+"   •   G  Dungeon   /   Duel "+(game.BOSSES[region] if region==d.stage else "a guard")
		ink(358,543,564,45)
		centered(573,"E     "+title,19,GOLD)
	if is_instance_valid(game.focus) and game.focus==point:
		ink(210,594,860,42)
		centered(621,game.LINES[game.trade_role(point)],18)
	elif game.timer>0 and game.note!="":
		ink(175,594,930,42)
		centered(621,game.note,17)
	ink(71,653,1138,43)
	centered(681,"Shift  Sprint     Alt  Walk   X  Jump   Space  Dash     E  Interact     T  Wind     J  Pack     M  Map     1–8  Hero     F8  LAN    F5/F9  Save/Load     Esc  Menu",16)

func book(j,d):
	ink(0,0,1280,720,Color("0e1120b0"))
	ink(83,52,1114,612,Color("111927fa"))
	ink(83,52,1114,3,GOLD)
	word(122,111,"FIELD JOURNAL",32)
	word(461,108,"%s    /    Level %d    •    %s"%[game.champion.ROSTER[game.selected],j.level(),"MAX" if j.level()==20 else "%d / 60 XP"%(d.xp%60)],20,JADE)
	word(1009,108,"%d coins"%d.coins,21,GOLD)
	rule(122,133,1036)
	word(122,172,"INVENTORY",17,GOLD)
	word(644,172,"SKILLS     /     %d POINTS AVAILABLE"%j.points(),17,GOLD)
	var items=[["Sunberries",d.berry],["Moon herbs",d.herbs],["Cedar wood",d.timber],["Sky crystals",d.crystal],["Iron",d.ore],["Hana tonics",d.tonic]]
	for i in 6:
		var x=122+int(i%2)*239
		var y=191+floori(i/2.)*53
		ink(x,y,225,45,Color("222e3d"))
		gem(x+18,y+22,7,Color(["ff7d70","99e499","dbaa77","79d7ed","bdbdd6","efb062"][i]))
		word(x+37,y+29,items[i][0],17)
		word(x+179,y+29,items[i][1],18,GOLD)
	word(122,375,"Stormfang   /   "+("Equipped   +25% damage" if d.equipped else ("Stowed" if d.blade else "Forge at the smith")),17)
	for i in j.SKILLS.size():
		var y=190+i*46
		var learned=j.SKILLS[i] in d.skills
		ink(643,y,515,40,Color("1d373a" if learned else "222e3d"))
		word(658,y+26,"✓" if learned else str(i+1),18,JADE if learned else GOLD)
		word(696,y+26,j.SKILLS[i],17,JADE if learned else PAPER)
		word(849,y+26,j.BENEFITS[i],16,MUTED)
	if "charter" in d.taken: word(122,397,"Crown charter   /   Dawnkeep",15,JADE)
	word(123,421,"1–5   Learn skill     •     B   Eat     C   Brew     H   Drink     I   Equip",16,GOLD)
	rule(122,442,1036)
	word(122,478,"FEVER IN HANA",16,GOLD)
	word(122,507,["Speak to Genzo at the village.","Bring Genzo two moon herbs.","The villagers have recovered."][d.medicine],17)
	word(646,478,"RIVER CROSSING",16,GOLD)
	word(646,507,["Speak to Tomoe near Hana market.","Bring iron from the forest cave to Tomoe.","The crossing is safe."][d.river],17)
	if game.timer>0: centered(558,game.note,18,JADE)
	rule(122,582,1036)
	centered(625,"J   Close     •     M   Map     •     F4   Weather     •     F2   Graphics     •     F6   Reduced motion     •     F10   Film",17)
