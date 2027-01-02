extends Node
## The one thing everything can reach: options, the saved journey, and what is awake.

signal woke(id: String)
signal changed(what: String)            # clamp, spark, stone, medal, paint
signal say(text: String, seconds: float)

const ORDER := ["marrow", "thresher", "heron", "wether", "widow"]
const SAVE := "user://journey.json"     # the first of three journeys; the others are journey2 and journey3
const CFG := "user://options.cfg"
const FRESH := {"v": 1, "awake": [], "clamps": [], "sparks": [], "stones": [], "mites": 0, "at": [], "times": {}, "ghosts": {}, "paint": 0, "paints": [0], "played": 0.0, "ended": false, "met": [], "falls": 0, "way": []}
## what a number of sparks gives: [sparks, name, words]
const GIFTS := [[6, "quick", "Quick spring: the kick comes back sooner"], [14, "reach", "Long tether: it finds hooks further away"], [24, "hop", "Second hop: jump twice in the air"], [36, "roll", "Oiled hub: more speed on the magnet roads"], [50, "bounce", "Soft landing: a long fall turns into speed"], [72, "gold", "Golden rims"]]

var opts := {}                          # from the command line
var world: World
var player: Node3D
var main: Node
var S := {}                             # the saved journey
var set_ := {"quality": -1, "learned": "", "scale": -1.0, "vsync": 1, "fps": 0, "window": 0, "fov": 68.0, "sens": 1.0, "pad_sens": 1.0, "invert": false, "invert_x": false, "shake": 1.0, "rumble": 1.0, "assist": 1.0, "steer": 1.0, "hearts": true, "updates": "ask", "version": "", "road_speed": 1.0, "keep": 1.0, "master": .9, "music": .8, "effects": .9, "voices": 1.0, "hints": true, "timer": false, "roll_toggle": false, "taps": false, "contrast": false, "flashes": 1.0, "rush": 1.0, "bright": 1.0, "back_sound": true, "text": 1.0, "tilt": 1.0, "lang": "", "mark": 0, "slot": 1, "keys": {}, "pads": {}}
var first_ := {}                        # the options as they come out of the box
var testing := false
var place := "valley"               # which world is open: valley or works
var dirty := false

func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); opts[kv[0]] = kv[1] if kv.size() > 1 else "1"
	testing = has("test") or has("shot") or has("bake") or has("film") or has("fetch")
	place = opt("place", "valley"); S = FRESH.duplicate(true); first_ = set_.duplicate(true)
	if not testing:
		load_options(); load_game(); Trouble.start()
		if Trouble.early >= 2: set_.quality = 0      # twice in a row it never got to the first screen: the lightest picture
	Words.use(opt("lang", set_.lang))
	if has("awake"): for id in opt("awake").split(","): S.awake.append(id)

func opt(k: String, d := "") -> String: return opts.get(k, d)
func has(k: String) -> bool: return opts.has(k)
func is_awake(id: String) -> bool: return id in S.awake
func gift(k: String) -> bool:
	for g in GIFTS: if g[1] == k: return S.sparks.size() >= g[0]
	return false

func _exit_tree() -> void:
	if not testing: Trouble.done()

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_APPLICATION_FOCUS_OUT: save_game()
	if w == NOTIFICATION_WM_CLOSE_REQUEST: save_options()

# --- the journey ------------------------------------------------------------------
const SLOTS := 3
var straight := false                   # a journey was just chosen: past the title, into it
func path(i: int) -> String: return SAVE if i <= 1 else "user://journey%d.json" % i
func used(i: int) -> bool: return started() if i == set_.slot else _read(i).get("played", 0.0) > 5.0
## a journey in one line, or nothing if it was never begun
func tell(i: int) -> String:
	var s := S if i == set_.slot else _read(i)
	if s.get("played", 0.0) <= 5.0: return ""
	var t := int(s.played); return Words.t("%s,  %d sparks,  %s") % [Words.t("The valley is awake") if s.ended else Words.t("%d of 5 giants awake") % s.awake.size(), s.sparks.size(), Words.t("%d h %02d min") % [t / 3600, t / 60 % 60] if t >= 3600 else Words.t("%d min") % maxi(1, t / 60)]
func choose(i: int) -> void:
	save_game(); set_.slot = clampi(i, 1, SLOTS); S = FRESH.duplicate(true); spoilt = false; dirty = false; if not testing: load_game()
	save_options(); straight = true
func started() -> bool: return S.played > 5.0

func save_game() -> void:
	if testing or not dirty or place != "valley": return      # the other worlds keep nothing yet, and must never write over the valley
	dirty = false
	var f := FileAccess.open(path(set_.slot) + ".new", FileAccess.WRITE)
	if f == null: dirty = true; return     # not written: try again
	var ok := f.store_string(_text()) and f.get_error() == OK; f.close()
	if not ok: dirty = true; return     # a full disk: the old one stays
	var d := DirAccess.open("user://")
	var n := path(set_.slot).get_file()
	if d.file_exists(n) and not spoilt: d.rename(n, n.get_basename() + ".bak")
	d.rename(n + ".new", n); spoilt = false
## the ghosts are long and seldom change: turning them into text every time would be felt
var ghost_text := ""
func _text() -> String:
	if ghost_text == "": ghost_text = JSON.stringify(S.ghosts)
	var rest := S.duplicate(); rest.erase("ghosts"); return JSON.stringify(rest).trim_suffix("}") + ",\"ghosts\":" + ghost_text + "}"
var spoilt := false                     # the file could not be read: never let it replace the good copy

func load_game() -> void:
	ghost_text = ""; var s := _read(set_.slot, true); if s.size(): S = s

## a saved journey made whole: the file, or the copies next to it
func _read(i: int, mine := false) -> Dictionary:
	var p0 := path(i)
	for p in [p0, p0 + ".new", p0.get_basename() + ".bak"]:
		if not FileAccess.file_exists(p): continue
		var j := JSON.new(); var d: Variant = j.data if j.parse(FileAccess.get_file_as_string(p)) == OK else null
		if d is Dictionary and d.get("v") is float and d.v == 1.0:
			var s := FRESH.duplicate(true)
			for k in FRESH: if d.has(k) and (typeof(d[k]) == typeof(FRESH[k]) or (FRESH[k] is int and d[k] is float)): s[k] = d[k] if not FRESH[k] is int else int(d[k])
			s.awake = s.awake.filter(func(a): return a in ORDER)
			for k in ["clamps", "sparks", "stones", "met", "awake"]:
				var l := []; for a in s[k]: if a is String and not a in l: l.append(a)
				s[k] = l
			s.paints = s.paints.filter(func(a): return a is float).map(func(a): return int(a))
			for k in s.times.keys(): if not s.times[k] is float: s.times.erase(k)
			for k in s.ghosts.keys(): if not (s.ghosts[k] is Array and s.ghosts[k].all(func(a): return a is float)): s.ghosts.erase(k)
			s.way = s.way.filter(func(a): return a is String and a in ORDER or a is Array and a.size() == 2 and a.all(func(b): return b is float and absf(b) < 2000.0)).slice(0, 5)
			if s.at.size() != 2 or not s.at[0] is String or not (s.at[1] is String or s.at[1] is float) or (s.at[0] == "stone" and not s.at[1] is float): s.at = []
			return s
		if p == p0 and mine: spoilt = true
	return {}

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
		if typeof(v) == typeof(set_[k]) or (v is float and set_[k] is int) or (v is int and set_[k] is float): set_[k] = type_convert(v, typeof(set_[k]))
		if LIMITS.has(k): set_[k] = type_convert(clampf(set_[k], LIMITS[k][0], LIMITS[k][1]), typeof(set_[k]))
	for k in ["keys", "pads"]:      # a button the game knows, and a number; anything else would break them all
		for a in set_[k].keys(): if not Controls.DEFAULT.has(a) or not set_[k][a] is int or absi(set_[k][a]) > 0x7ffffff or (k == "pads" and (set_[k][a] < 0 or set_[k][a] > 109)): set_[k].erase(a)
const LIMITS := {"road_speed": [.6, 1.4], "keep": [0, 1.5], "quality": [-1, 3], "scale": [-1, 1], "vsync": [0, 1], "fps": [0, 1000], "window": [0, 2], "fov": [55, 110], "flashes": [0, 1], "rush": [0, 1], "bright": [.7, 1.4], "sens": [.2, 3], "pad_sens": [.3, 2.5], "shake": [0, 1], "rumble": [0, 1], "assist": [0, 1.5], "steer": [.5, 2], "master": [0, 1], "music": [0, 1], "effects": [0, 1], "voices": [0, 1], "text": [.85, 1.4], "tilt": [0, 1], "mark": [0, 4], "slot": [1, SLOTS]}

func save_options() -> void:
	if testing: return
	var c := ConfigFile.new()
	for k in set_: c.set_value("options", k, set_[k])
	c.save(CFG)
