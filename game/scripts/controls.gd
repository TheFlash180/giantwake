class_name Controls
extends Node
## Every button in the game, which device is in the player's hands, and what to call its buttons.

signal device_changed
signal caught(code: int, on_pad: bool)

## action: [key (or minus a mouse button), second key, pad button (100 + axis for a trigger)]
const DEFAULT := {
	"jump": [KEY_SPACE, 0, JOY_BUTTON_A], "kick": [-MOUSE_BUTTON_LEFT, KEY_F, JOY_BUTTON_X], "roll": [KEY_SHIFT, 0, 100 + JOY_AXIS_TRIGGER_RIGHT], "brake": [KEY_CTRL, 0, 100 + JOY_AXIS_TRIGGER_LEFT], "tether": [-MOUSE_BUTTON_RIGHT, KEY_Q, JOY_BUTTON_LEFT_SHOULDER],
	"use": [KEY_E, 0, JOY_BUTTON_Y], "recall": [KEY_R, 0, JOY_BUTTON_B], "map": [KEY_TAB, KEY_M, JOY_BUTTON_BACK], "photo": [KEY_P, 0, JOY_BUTTON_DPAD_UP], "recentre": [KEY_C, -MOUSE_BUTTON_MIDDLE, JOY_BUTTON_RIGHT_STICK], "sprint": [KEY_X, 0, JOY_BUTTON_LEFT_STICK],
	"pause": [KEY_ESCAPE, 0, JOY_BUTTON_START], "fwd": [KEY_W, 0, -1], "back": [KEY_S, 0, -1], "left": [KEY_A, 0, -1], "right": [KEY_D, 0, -1],
}
const LABELS := {"jump": "Jump, glide", "kick": "Kick", "roll": "Wheel, and its speed", "brake": "Brake", "sprint": "Run faster", "tether": "Tether", "use": "Use, read", "recall": "Back to the last lamp", "map": "Map", "photo": "Photo", "recentre": "Look ahead", "fwd": "Forward", "back": "Backward", "left": "Left", "right": "Right"}
var pad := false            # is a controller being used right now?
var kind := "xbox"          # xbox, ps, nintendo, deck
var device := 0
var mouse := Vector2.ZERO   # since last read
var fake := {}              # tests press buttons here
var catching := ""          # waiting for a new key for this action
var catching_pad := false
var deaf := Vector2i(-9, -9)   # the button that closed a menu must not also do something in the game

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; bind()
	Input.joy_connection_changed.connect(func(_d, on):
		_detect()
		if not on and catching != "" and catching_pad: _drop_catch()
		if not on and Game.main and Game.main.playing(): Game.main.menu.open("pause"))   # the controller fell asleep
	_detect(); if not Input.get_connected_joypads().is_empty(): pad = true

func code(a: String, col: int) -> int:
	var o: Dictionary = Game.set_.pads if col == 2 else Game.set_.keys
	return int(o[a]) if o.has(a) and col != 1 else (0 if col == 1 and o.has(a) else DEFAULT[a][col])

func bind() -> void:
	for a in DEFAULT:
		if InputMap.has_action(a): InputMap.action_erase_events(a)
		else: InputMap.add_action(a, .18)
		for c in 2: _key(a, code(a, c))
		var p := code(a, 2)
		if p >= 100: _axis(a, p - 100, 1)
		elif p >= 0: var j := InputEventJoypadButton.new(); j.button_index = p as JoyButton; j.device = -1; InputMap.action_add_event(a, j)
	_axis("left", JOY_AXIS_LEFT_X, -1); _axis("right", JOY_AXIS_LEFT_X, 1); _axis("fwd", JOY_AXIS_LEFT_Y, -1); _axis("back", JOY_AXIS_LEFT_Y, 1)
	for q in [["look_l", JOY_AXIS_RIGHT_X, -1, KEY_LEFT], ["look_r", JOY_AXIS_RIGHT_X, 1, KEY_RIGHT], ["look_u", JOY_AXIS_RIGHT_Y, -1, KEY_UP], ["look_d", JOY_AXIS_RIGHT_Y, 1, KEY_DOWN]]:
		if InputMap.has_action(q[0]): InputMap.action_erase_events(q[0])
		else: InputMap.add_action(q[0], .14)
		_axis(q[0], q[1], q[2]); if not DEFAULT.keys().any(func(a): return code(a, 0) == q[3]): _key(q[0], q[3])   # arrows used for walking do not turn the camera as well
	for q in [["tab_l", JOY_BUTTON_LEFT_SHOULDER, KEY_Q], ["tab_r", JOY_BUTTON_RIGHT_SHOULDER, KEY_E]]:
		if not InputMap.has_action(q[0]): InputMap.add_action(q[0]); _key(q[0], q[2]); var j := InputEventJoypadButton.new(); j.button_index = q[1]; j.device = -1; InputMap.action_add_event(q[0], j)
	# the engine itself gives menus no A or B
	for q in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var j := InputEventJoypadButton.new(); j.button_index = q[1]; j.device = -1
		if not InputMap.action_has_event(q[0], j): InputMap.action_add_event(q[0], j)
	device_changed.emit()

func _key(a: String, k: int) -> void:
	if k > 0: var e := InputEventKey.new(); e.physical_keycode = k as Key; InputMap.action_add_event(a, e)
	elif k < 0: var m := InputEventMouseButton.new(); m.button_index = -k as MouseButton; InputMap.action_add_event(a, m)
func _axis(a: String, ax: int, v: float) -> void:
	var e := InputEventJoypadMotion.new(); e.axis = ax as JoyAxis; e.axis_value = v; e.device = -1; InputMap.action_add_event(a, e)

## give an action a new key or button; whatever had it before gets the old one
func rebind(a: String, c: int, on_pad: bool) -> void:
	var o: Dictionary = Game.set_.pads if on_pad else Game.set_.keys; var col := 2 if on_pad else 0; var old := code(a, col)
	for b in DEFAULT:
		if b == a: continue
		if code(b, col) == c: o[b] = old
		elif not on_pad and code(b, 1) == c: o[b] = code(b, 0)   # it was the other's second key: that one goes
	o[a] = c; Game.save_options(); bind()
func reset_binds() -> void: Game.set_.keys = {}; Game.set_.pads = {}; Game.save_options(); bind()

func _detect() -> void:
	var l := Input.get_connected_joypads()
	if l.is_empty(): _set_pad(false); return
	if not device in l: device = l[0]
	var nm := Input.get_joy_name(device).to_lower()
	kind = "ps" if ("sony" in nm or "dualsense" in nm or "dualshock" in nm or "ps3" in nm or "ps4" in nm or "ps5" in nm or "playstation" in nm) else ("nintendo" if ("nintendo" in nm or "switch" in nm or "joy-con" in nm) else "xbox")
	device_changed.emit()

func _set_pad(on: bool) -> void:
	if pad != on: pad = on; device_changed.emit()

func _input(e: InputEvent) -> void:
	if catching != "" and e.is_pressed() and not e.is_echo():
		var c := 0; var ok := false
		if e is InputEventKey and e.physical_keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); _drop_catch(); return
		if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START: get_viewport().set_input_as_handled(); _drop_catch(); return
		if catching_pad and e is InputEventJoypadButton: c = e.button_index; ok = true
		elif catching_pad and e is InputEventJoypadMotion and e.axis >= JOY_AXIS_TRIGGER_LEFT and e.axis_value > .6: c = 100 + e.axis; ok = true
		elif not catching_pad and e is InputEventKey: c = e.physical_keycode; ok = c != 0
		elif not catching_pad and e is InputEventMouseButton and e.button_index < 4 or (not catching_pad and e is InputEventMouseButton and e.button_index > 7): c = -e.button_index; ok = true
		get_viewport().set_input_as_handled()
		if ok: var a := catching; catching = ""; rebind(a, c, catching_pad); caught.emit(c, catching_pad)
		return
	if e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: mouse += e.relative
		if e.relative.length() > 3.0: _set_pad(false)
	elif e is InputEventKey or e is InputEventMouseButton: _set_pad(false)
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > .35):
		if e.device != device: device = e.device; _detect()
		_set_pad(true)

func move() -> Vector2:
	if fake.has("move"): return fake.move
	return Input.get_vector("left", "right", "fwd", "back", .16)
func look() -> Vector2: return Input.get_vector("look_l", "look_r", "look_u", "look_d", .14) if fake.is_empty() else Vector2.ZERO
func take_mouse() -> Vector2: var m := mouse; mouse = Vector2.ZERO; return m
func strength(a: String) -> float: return float(fake[a]) if fake.has(a) else Input.get_action_strength(a)
func held(a: String) -> bool: return bool(fake[a]) if fake.has(a) else Input.is_action_pressed(a)
func hit(a: String) -> bool:
	if fake.has(a + "!"): fake.erase(a + "!"); return true
	return Input.is_action_just_pressed(a) and Engine.get_process_frames() > deaf.x and Engine.get_physics_frames() > deaf.y
func deafen() -> void: deaf = Vector2i(Engine.get_process_frames() + 1, Engine.get_physics_frames() + 1)
func _drop_catch() -> void: catching = ""; caught.emit(0, false)

func rumble(weak: float, strong: float, t: float) -> void:
	var k: float = Game.set_.rumble
	knock = Time.get_ticks_msec() + int(t * 1000.0)
	if pad and k > 0.0: Input.start_joy_vibration(device, clampf(weak * k, 0, 1), clampf(strong * k, 0, 1), t)
## the road under the wheel: quieter than any knock, and never in the way of one
func hum(weak: float, strong: float, t: float) -> void:
	if Time.get_ticks_msec() < knock: return
	hums += 1; var k: float = Game.set_.rumble; if pad and k > 0.0: Input.start_joy_vibration(device, clampf(weak * k, 0, 1), clampf(strong * k, 0, 1), t)
var knock := 0
var hums := 0

const PADS := {
	"xbox": {0: "A", 1: "B", 2: "X", 3: "Y", 4: "View", 6: "Menu", 7: "LS", 8: "RS", 9: "LB", 10: "RB", 11: "Up", 12: "Down", 13: "Left", 14: "Right", 104: "LT", 105: "RT"},
	"ps": {0: "Cross", 1: "Circle", 2: "Square", 3: "Triangle", 4: "Share", 6: "Options", 7: "L3", 8: "R3", 9: "L1", 10: "R1", 11: "Up", 12: "Down", 13: "Left", 14: "Right", 104: "L2", 105: "R2"},
	"nintendo": {0: "B", 1: "A", 2: "Y", 3: "X", 4: "Minus", 6: "Plus", 7: "LS", 8: "RS", 9: "L", 10: "R", 11: "Up", 12: "Down", 13: "Left", 14: "Right", 104: "ZL", 105: "ZR"},
}
func key_name(c: int) -> String:
	if c < 0: return Words.t({-1: "Left click", -2: "Right click", -3: "Middle click"}.get(c, "Mouse %d" % -c))
	if c == 0: return "-"
	return {KEY_ESCAPE: "Esc", KEY_CTRL: "Ctrl"}.get(c, OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(c as Key) if DisplayServer.get_name() != "headless" else c as Key))
func pad_name(c: int) -> String: return PADS[kind].get(c, "Button %d" % c)
func name_of(a: String) -> String:
	if a == "move": return ("LS" if kind == "xbox" else "L stick") if pad else "WASD" if Game.set_.keys.is_empty() else "%s %s %s %s" % [key_name(code("fwd", 0)), key_name(code("left", 0)), key_name(code("back", 0)), key_name(code("right", 0))]
	if a == "look": return ("RS" if kind == "xbox" else "R stick") if pad else "Mouse"
	if a == "back_": return pad_name(1) if pad else "Esc"
	if a == "ok_": return pad_name(0) if pad else "Enter"
	if a == "mark_": return pad_name(2) if pad else "F"
	if a == "tab_l": return pad_name(9) if pad else "Q"
	if a == "tab_r": return pad_name(10) if pad else "E"
	return pad_name(code(a, 2)) if pad else key_name(code(a, 0))
