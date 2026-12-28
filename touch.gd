extends CanvasLayer
# On-screen controls for phones. Buttons feed the same key and mouse events the
# desktop build uses, so gameplay code is shared.

const RADIUS=110.0
var world
var stick_id=-1
var look_id=-1
var origin=Vector2(170,520)
var knob=Vector2.ZERO
var held={}
var pressed={}
var pad
var hero_index=0

# name: [centre, radius, keycode (0 = slash), screens]
const BUTTONS={
 "SLASH":[Vector2(1150,560),78,0,"play"],
 "PARRY":[Vector2(995,600),56,KEY_F,"play"],
 "DODGE":[Vector2(1180,405),56,KEY_SPACE,"play"],
 "ART":[Vector2(1020,465),50,KEY_Q,"play"],
 "ULT":[Vector2(900,500),50,KEY_R,"play"],
 "TALK":[Vector2(870,610),44,KEY_E,"play"],
 "HERO":[Vector2(1200,160),44,-1,"play"],
 "PAUSE":[Vector2(1200,58),38,KEY_ESCAPE,"play"],
 "PLAY":[Vector2(820,560),80,KEY_ENTER,"menu"],
 "ART BOOK":[Vector2(1010,560),62,KEY_G,"menu"],
 "MAP":[Vector2(1160,560),62,KEY_M,"menu"],
 "<":[Vector2(90,360),60,KEY_LEFT,"book"],
 ">":[Vector2(1190,360),60,KEY_RIGHT,"book"],
 "CLOSE":[Vector2(1200,70),52,KEY_ESCAPE,"book"],
}

func _ready():
 layer=2
 process_mode=Node.PROCESS_MODE_ALWAYS
 pad=Control.new()
 pad.mouse_filter=Control.MOUSE_FILTER_IGNORE
 pad.set_anchors_preset(Control.PRESET_FULL_RECT)
 pad.draw.connect(paint)
 add_child(pad)

func screen():
 if world.gallery: return "book"
 return "play" if world.state=="play" else "menu"

func visible_button(name):
 if BUTTONS[name][3]!=screen(): return false
 if name=="TALK": return world.resident.visible
 return true

func paint():
 var font=ThemeDB.fallback_font
 if screen()=="play":
  var base=origin if stick_id>=0 else Vector2(170,520)
  pad.draw_circle(base,RADIUS,Color(0,0,0,.25))
  pad.draw_arc(base,RADIUS,0,TAU,48,Color(1,.94,.8,.5),3)
  pad.draw_circle(base+knob,44,Color(1,.94,.8,.55))
 for name in BUTTONS:
  if not visible_button(name): continue
  var b=BUTTONS[name]
  pad.draw_circle(b[0],b[1],Color(1,.8,.45,.6) if pressed.values().has(name) else Color(.06,.06,.12,.5))
  pad.draw_arc(b[0],b[1],0,TAU,48,Color(1,.94,.8,.7),2.5)
  var size=font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,20)
  pad.draw_string(font,b[0]+Vector2(-size.x/2,7),name,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("fff0c8"))

func send_key(code,down):
 var ev=InputEventKey.new()
 ev.keycode=code
 ev.pressed=down
 Input.parse_input_event(ev)

func hold(code,down):
 if held.get(code,false)==down: return
 held[code]=down
 send_key(code,down)

func move_stick(offset):
 knob=offset.limit_length(RADIUS)
 var v=knob/RADIUS
 hold(KEY_A,v.x<-.38)
 hold(KEY_D,v.x>.38)
 hold(KEY_W,v.y<-.38)
 hold(KEY_S,v.y>.38)
 hold(KEY_SHIFT,offset.length()>RADIUS*1.35)

func release_stick():
 stick_id=-1
 move_stick(Vector2.ZERO)

func press(name):
 var code=BUTTONS[name][2]
 if code==0:
  var ev=InputEventMouseButton.new()
  ev.button_index=MOUSE_BUTTON_LEFT
  ev.pressed=true
  Input.parse_input_event(ev)
 elif code==-1:
  send_key(KEY_1+(world.chosen+1)%8,true)
 else:
  send_key(code,true)
  send_key(code,false)

func _input(ev):
 if ev is InputEventScreenTouch:
  if ev.pressed:
   for name in BUTTONS:
    if visible_button(name) and ev.position.distance_to(BUTTONS[name][0])<=BUTTONS[name][1]*1.12:
     pressed[ev.index]=name
     press(name)
     return
   if screen()!="play": return
   if ev.position.x<520 and stick_id<0:
    stick_id=ev.index
    origin=ev.position
   elif look_id<0: look_id=ev.index
  else:
   pressed.erase(ev.index)
   if ev.index==stick_id: release_stick()
   if ev.index==look_id: look_id=-1
 elif ev is InputEventScreenDrag:
  if ev.index==stick_id: move_stick(ev.position-origin)
  elif ev.index==look_id and world.state=="play":
   world.yaw=wrapf(world.yaw-ev.relative.x*.005,-PI,PI)
   world.pitch=clampf(world.pitch+ev.relative.y*.004,.065,.65)

func _process(_dt):
 if screen()!="play" and stick_id>=0: release_stick()
 pad.queue_redraw()
