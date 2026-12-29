extends RefCounted

# Keep stick movement local. No injected keyboard state to survive scene changes.
var sprint := false
var move := Vector2.ZERO
var look := Vector2.ZERO
var device := -1

func motion(event: InputEventJoypadMotion):
	device = event.device
	match event.axis:
		JOY_AXIS_LEFT_X: move.x = event.axis_value
		JOY_AXIS_LEFT_Y: move.y = event.axis_value
		JOY_AXIS_RIGHT_X: look.x = event.axis_value
		JOY_AXIS_RIGHT_Y: look.y = event.axis_value

func direction():
	return move.normalized() if move.length()>.25 else Vector2.ZERO

func orbit(dt):
	if device != -1 and device not in Input.get_connected_joypads():
		move = Vector2.ZERO
		look = Vector2.ZERO
		device = -1
	# Clamp square-gated diagonals and soften small corrections near center.
	var strength=clampf((look.length()-.18)/.82,0,1)
	return look.normalized()*strength*strength*dt*2.05

static func button(event: InputEventJoypadButton, title: bool, journey: bool):
	var code = {
		JOY_BUTTON_A: KEY_ENTER if title else KEY_E,
		JOY_BUTTON_Y: KEY_J if title else KEY_Q,
		JOY_BUTTON_B: KEY_SPACE,
		JOY_BUTTON_START: KEY_ENTER if title else KEY_ESCAPE,
		JOY_BUTTON_LEFT_SHOULDER: KEY_F,
		JOY_BUTTON_RIGHT_STICK: KEY_V if journey else KEY_C,
		JOY_BUTTON_LEFT_STICK: KEY_L if journey else KEY_F7,
		JOY_BUTTON_DPAD_LEFT: KEY_1,
		JOY_BUTTON_DPAD_RIGHT: KEY_2,
		JOY_BUTTON_DPAD_UP: KEY_T,
		JOY_BUTTON_BACK: KEY_M
	}.get(event.button_index)
	if code:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = event.pressed
		return key
	if event.button_index in [JOY_BUTTON_X,JOY_BUTTON_RIGHT_SHOULDER]:
		var click := InputEventMouseButton.new()
		click.button_index = 2 if journey and event.button_index==JOY_BUTTON_RIGHT_SHOULDER else 1
		click.pressed = event.pressed
		return click
	return null
