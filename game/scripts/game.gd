extends Node
## The one thing everything can reach: options, the saved journey, and what is awake.

signal woke(id: String)
signal changed(what: String)            # clamp, spark, stone, medal, paint
signal say(text: String, seconds: float)

const ORDER := ["marrow", "thresher", "heron", "wether", "widow"]
const SAVE := "user://journey.json"
const CFG := "user://options.cfg"
const FRESH := {"v": 1, "awake": [], "clamps": [], "sparks": [], "stones": [], "mites": 0, "at": [], "times": {}, "ghosts": {}, "paint": 0, "paints": [0], "played": 0.0, "ended": false, "met": [], "falls": 0}
## what a number of sparks gives: [sparks, name, words]
const GIFTS := [[6, "quick", "Quick spring: the kick comes back sooner"], [14, "reach", "Long tether: it finds hooks further away"], [24, "hop", "Second hop: jump twice in the air"], [36, "roll", "Oiled hub: more speed on the magnet roads"], [50, "bounce", "Soft landing: a long fall turns into speed"], [72, "gold", "Golden rims"]]

var opts := {}                          # from the command line
var world: World
var player: Node3D
var main: Node
var S := {}                             # the saved journey
var set_ := {"quality": -1, "scale": -1.0, "vsync": 1, "fps": 0, "window": 0, "fov": 68.0, "sens": 1.0, "pad_sens": 1.0, "invert": false, "invert_x": false, "shake": 1.0, "rumble": 1.0, "assist": 1.0, "master": .9, "music": .8, "effects": .9, "voices": 1.0, "hints": true, "timer": false, "roll_toggle": false, "contrast": false, "flashes": 1.0, "rush": 1.0, "bright": 1.0, "back_sound": true, "text": 1.0, "keys": {}, "pads": {}}
var first_ := {}                        # the options as they come out of the box
var testing := false
var dirty := false

func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); opts[kv[0]] = kv[1] if kv.size() > 1 else "1"
	testing = has("test") or has("shot") or has("bake") or has("film")
	S = FRESH.duplicate(true); first_ = set_.duplicate(true)
	if not testing: load_options(); load_game()
	if has("awake"): for id in opt("awake").split(","): S.awake.append(id)

func opt(k: String, d := "") -> String: return opts.get(k, d)
func has(k: String) -> bool: return opts.has(k)
func is_awake(id: String) -> bool: return id in S.awake
func gift(k: String) -> bool:
	for g in GIFTS: if g[1] == k: return S.sparks.size() >= g[0]
	return false

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_APPLICATION_FOCUS_OUT: save_game()

# --- the journey ------------------------------------------------------------------
func started() -> bool: return S.played > 5.0

func save_game() -> void:
	if testing or not dirty: return
	dirty = false
	var f := FileAccess.open(SAVE + ".new", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(S)); f.close()
	var d := DirAccess.open("user://")
	if d.file_exists("journey.json"): d.rename("journey.json", "journey.bak")
	d.rename("journey.json.new", "journey.json")

func load_game() -> void:
	for p in [SAVE, "user://journey.bak"]:
		if not FileAccess.file_exists(p): continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary and d.get("v") == 1.0:
			for k in FRESH: if d.has(k) and (typeof(d[k]) == typeof(FRESH[k]) or (FRESH[k] is int and d[k] is float)): S[k] = d[k] if not FRESH[k] is int else int(d[k])
			S.awake = S.awake.filter(func(a): return a in ORDER)
			for i in S.paints.size(): S.paints[i] = int(S.paints[i])
			return

func new_game() -> void:
	var keep := {"times": S.times, "ghosts": S.ghosts, "paints": S.paints, "paint": S.paint}
	S = FRESH.duplicate(true); S.merge(keep, true); dirty = true; save_game()

func add(list: String, what: String) -> bool:
	if what in S[list]: return false
	S[list].append(what); dirty = true; changed.emit(list); return true

# --- options ----------------------------------------------------------------------
func load_options() -> void:
	var c := ConfigFile.new()
	if c.load(CFG) != OK: return
	for k in set_:
		var v: Variant = c.get_value("options", k, set_[k])
		if typeof(v) == typeof(set_[k]) or (v is float and set_[k] is int) or (v is int and set_[k] is float): set_[k] = v

func save_options() -> void:
	if testing: return
	var c := ConfigFile.new()
	for k in set_: c.set_value("options", k, set_[k])
	c.save(CFG)
