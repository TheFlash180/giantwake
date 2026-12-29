class_name Controls
extends Node
## Every button in the game, which device is in the player's hands, and what to call its buttons.

signal device_changed

const PAD_NONE := -1
const ACTIONS := {
	# action: [keys, mouse button, pad button]
	"jump": [[KEY_SPACE], 0, JOY_BUTTON_A], "kick": [[KEY_F], MOUSE_BUTTON_LEFT, JOY_BUTTON_X], "use": [[KEY_E], 0, JOY_BUTTON_Y],
	"recall": [[KEY_R], 0, JOY_BUTTON_B], "map": [[KEY_TAB, KEY_M], 0, JOY_BUTTON_BACK], "pause": [[KEY_ESCAPE], 0, JOY_BUTTON_START],
	"photo": [[KEY_P], 0, JOY_BUTTON_DPAD_UP], "recentre": [[KEY_C], MOUSE_BUTTON_MIDDLE, JOY_BUTTON_RIGHT_STICK],
}
var pad := false            # is a controller being used right now?
var kind := "xbox"          # xbox, ps, nintendo
var device := 0
var mouse := Vector2.ZERO   # since last read
var rumble_on := 1.0
var fake := {}              # tests press buttons here

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_axis("left", JOY_AXIS_LEFT_X, -1, [KEY_A]); _axis("right", JOY_AXIS_LEFT_X, 1, [KEY_D])
	_axis("fwd", JOY_AXIS_LEFT_Y, -1, [KEY_W]); _axis("back", JOY_AXIS_LEFT_Y, 1, [KEY_S])
	_axis("look_l", JOY_AXIS_RIGHT_X, -1, [KEY_LEFT]); _axis("look_r", JOY_AXIS_RIGHT_X, 1, [KEY_RIGHT])
	_axis("look_u", JOY_AXIS_RIGHT_Y, -1, [KEY_UP]); _axis("look_d", JOY_AXIS_RIGHT_Y, 1, [KEY_DOWN])
	_axis("roll", JOY_AXIS_TRIGGER_RIGHT, 1, [KEY_SHIFT]); _axis("tether", JOY_AXIS_TRIGGER_LEFT, 1, [KEY_Q])
	_mouse("tether", MOUSE_BUTTON_RIGHT)
	for a in ACTIONS:
		_make(a)
		for k in ACTIONS[a][0]: _key(a, k)
		if ACTIONS[a][1]: _mouse(a, ACTIONS[a][1])
		var j := InputEventJoypadButton.new(); j.button_index = ACTIONS[a][2]; j.device = -1; InputMap.action_add_event(a, j)
	Input.joy_connection_changed.connect(func(_d, _c): _detect())
	_detect()

func _make(a: String) -> void:
	if not InputMap.has_action(a): InputMap.add_action(a, .18)
func _key(a: String, k: int) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
func _mouse(a: String, b: int) -> void:
	var e := InputEventMouseButton.new(); e.button_index = b; InputMap.action_add_event(a, e)
func _axis(a: String, ax: int, v: float, keys: Array) -> void:
	_make(a)
	var e := InputEventJoypadMotion.new(); e.axis = ax; e.axis_value = v; e.device = -1; InputMap.action_add_event(a, e)
	for k in keys: _key(a, k)

func _detect() -> void:
	var l := Input.get_connected_joypads()
	if l.is_empty(): _set_pad(false); return
	device = l[0]
	var nm := Input.get_joy_name(device).to_lower()
	kind = "ps" if ("sony" in nm or "dualsense" in nm or "dualshock" in nm or "ps4" in nm or "ps5" in nm or "playstation" in nm) else ("nintendo" if ("nintendo" in nm or "switch" in nm or "joy-con" in nm) else "xbox")
	device_changed.emit()

func _set_pad(on: bool) -> void:
	if pad != on: pad = on; device_changed.emit()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		mouse += e.relative
		if e.relative.length() > 3.0: _set_pad(false)
	elif e is InputEventKey or e is InputEventMouseButton: _set_pad(false)
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > .35):
		if e.device != device: device = e.device; _detect()
		_set_pad(true)

func move() -> Vector2:
	if fake.has("move"): return fake.move
	return Input.get_vector("left", "right", "fwd", "back", .16)
func look() -> Vector2: return Input.get_vector("look_l", "look_r", "look_u", "look_d", .14)
func take_mouse() -> Vector2: var m := mouse; mouse = Vector2.ZERO; return m
func strength(a: String) -> float: return float(fake[a]) if fake.has(a) else Input.get_action_strength(a)
func held(a: String) -> bool: return bool(fake[a]) if fake.has(a) else Input.is_action_pressed(a)
func hit(a: String) -> bool:
	if fake.has(a + "!"): fake.erase(a + "!"); return true
	return Input.is_action_just_pressed(a)

func rumble(weak: float, strong: float, t: float) -> void:
	if pad and rumble_on > 0.0: Input.start_joy_vibration(device, clampf(weak * rumble_on, 0, 1), clampf(strong * rumble_on, 0, 1), t)

const NAMES := {
	"xbox": {"jump": "A", "kick": "X", "use": "Y", "recall": "B", "roll": "RT", "tether": "LT", "map": "View", "pause": "Menu", "move": "LS", "look": "RS", "photo": "D-pad up", "recentre": "RS click"},
	"ps": {"jump": "Cross", "kick": "Square", "use": "Triangle", "recall": "Circle", "roll": "R2", "tether": "L2", "map": "Create", "pause": "Options", "move": "LS", "look": "RS", "photo": "D-pad up", "recentre": "R3"},
	"nintendo": {"jump": "B", "kick": "Y", "use": "X", "recall": "A", "roll": "ZR", "tether": "ZL", "map": "-", "pause": "+", "move": "LS", "look": "RS", "photo": "D-pad up", "recentre": "RS click"},
	"keys": {"jump": "Space", "kick": "Left click", "use": "E", "recall": "R", "roll": "Shift", "tether": "Right click", "map": "Tab", "pause": "Esc", "move": "WASD", "look": "Mouse", "photo": "P", "recentre": "C"},
}
func name_of(a: String) -> String: return NAMES[kind if pad else "keys"].get(a, a)
