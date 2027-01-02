extends Node
## New versions. The game asks one question of its own download page (is there a newer one?), says so in a corner, and does what
## the player chooses: update now, or when the game is closed. Nothing about the player or the computer is sent.
##
## What is fetched lands in user://update, piece by piece, so a lost connection or a closed game costs one piece. It is run only
## if its size and SHA-256 are those the page gave. The installer then swaps the files (packaging/giantwake.nsi, /UPDATE).

signal turned                                    # something changed: the page that shows it is built again

const HOME := "https://github.com/TheFlash180/giantwake/releases"
const FEED := HOME + "/latest/download/latest.json"
const DIR := "user://update/"
const PIECE := 8 * 1024 * 1024
const SMALL := 1024 * 1024                      # while somebody is playing: small pieces with a rest between them, two or three a second at most
const ALIVE := DIR + "alive"                     # the copy that goes on fetching after the game is closed says here that it lives
const STOP := DIR + "stop"
enum {NONE, LOOKING, FOUND, LOADING, READY, STUCK}

var state := NONE
var new_ := {}                                   # version, size, sha256, notes
var plan := ""                                   # "" nothing chosen, "now", "close"
var told := false
var by_hand := false                             # this copy cannot replace itself (Linux, or not put here by the installer)
var got := 0                                     # bytes on the disk
var last_fail := ""
var feed := FEED
var files := ""                                  # where the installer is; from the version, never from what the page says
var http: HTTPRequest
var ran := []                                    # what was started, for the tests
var ahead := 0.0
var look_in := 3.0
var still := 0.0
var seen := 0
var tries := 0
var busy := false
var turn := 0                                     # which request is the one waited for: a dropped one must not take the next one's answer
var gone := false
var toast: Control
var layer: CanvasLayer

static func mine() -> String: return str(ProjectSettings.get_setting("application/config/version"))
static func is_version(v: Variant) -> bool:
	if not v is String or v.length() > 12: return false
	var p: PackedStringArray = v.split("."); if p.size() != 3: return false
	for q in p: if not q.is_valid_int() or q.begins_with("-") or q.begins_with("+"): return false
	return true
static func newer(a: String, b: String) -> bool:
	var p := a.split("."); var q := b.split(".")
	for i in 3: if int(p[i]) != int(q[i]): return int(p[i]) > int(q[i])
	return false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# only this computer may stand in for the real page, for trying things out
	if Game.opt("feed").begins_with("http://127.0.0.1:"): feed = Game.opt("feed")
	elif Game.testing or Game.has("proof") or not OS.has_feature("template"): set_process(false); return
	by_hand = feed == FEED and not (OS.get_name() == "Windows" and FileAccess.file_exists(OS.get_executable_path().get_base_dir().path_join("Uninstall.exe")))
	DirAccess.make_dir_recursive_absolute(DIR)
	http = HTTPRequest.new(); http.use_threads = true; http.download_chunk_size = 262144; add_child(http)
	if Game.has("fetch"): _after(); return
	if FileAccess.file_exists(ALIVE) and _age(ALIVE) < 10: _put(STOP, "")      # the game is back: it fetches the rest itself
	_tidy()

func _age(p: String) -> float: return Time.get_unix_time_from_system() - FileAccess.get_modified_time(p)
func _put(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE); if f: f.store_string(s); f.close()
func _part() -> String: return DIR + "Giantwake-%s.part" % new_.version
func _whole() -> String: return DIR + "Giantwake-%s.exe" % new_.version

## what an older update left behind
func _tidy() -> void:
	for f in DirAccess.get_files_at(DIR):
		var v := f.trim_prefix("Giantwake-").get_basename()
		if f.begins_with("Giantwake-") and (not is_version(v) or not newer(v, mine())): DirAccess.remove_absolute(DIR + f)

func _process(dt: float) -> void:
	if state == LOADING and http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		# no byte for 25 seconds: that connection is dead, whatever it says
		var n := http.get_downloaded_bytes(); still = 0.0 if n != seen else still + dt; seen = n; ahead = float(n)
		if still > 25.0: _drop(); _again("The connection went quiet.")
	if Game.has("fetch"): return
	look_in -= dt
	if look_in <= 0.0:
		look_in = 3.0 * 3600.0
		if Game.set_.updates != "off" and state in [NONE, FOUND, STUCK] and plan == "": look()
	if state in [FOUND, READY] and not told and _may_tell(): told = true; _tell()

# --- asking ------------------------------------------------------------------------
func look() -> void:
	if busy or state in [LOADING, READY]: return
	busy = true; var was := state; state = LOOKING if was != FOUND else FOUND; http.timeout = 20.0
	if http.request(feed, ["Cache-Control: no-cache"]) != OK: busy = false; state = was; _missed(); return
	turn += 1; var me := turn; var r: Array = await http.request_completed; if me != turn: return
	busy = false
	var d := _read(r[3]) if r[0] == OK and r[1] == 200 else {}
	if d.is_empty(): _missed()
	else: misses = 0
	if d.is_empty() or not newer(d.version, mine()): state = was if d.is_empty() else NONE; turned.emit(); return
	if new_.get("version", "") != d.version: told = false
	new_ = d; files = feed.get_base_dir() if feed != FEED else HOME + "/download/v" + d.version
	state = FOUND; got = _have()
	if by_hand: turned.emit(); return
	if FileAccess.file_exists(_whole()):
		if await _right(_whole()): got = new_.size; state = READY; plan = "close"
		else: DirAccess.remove_absolute(_whole())
	if state == FOUND and (Game.set_.updates == "auto" or _chosen() == new_.version): begin("close")
	turned.emit()

## no answer: a slow start, or the network is not up yet. It asks again soon, then less and less often
var misses := 0
const AGAIN := [20.0, 60.0, 300.0, 900.0]
func _missed() -> void: look_in = AGAIN[mini(misses, AGAIN.size() - 1)]; misses += 1

## only what looks exactly like an answer is believed
static func _read(b: PackedByteArray) -> Dictionary:
	if b.size() > 20000: return {}
	var j := JSON.new(); if j.parse(b.get_string_from_utf8()) != OK or not j.data is Dictionary: return {}
	var d: Dictionary = j.data
	if not is_version(d.get("version")) or not d.get("size") is float or not d.get("sha256") is String: return {}
	if d.size < 1000 or d.size > 4.0e9 or d.sha256.length() != 64 or not d.sha256.is_valid_hex_number(): return {}
	var n := []; if d.get("notes") is Array: for s in d.notes: if s is String and n.size() < 7: n.append(s.left(90).replace("\n", " "))
	return {"version": d.version, "size": int(d.size), "sha256": d.sha256.to_lower(), "notes": n}

func _chosen() -> String: return FileAccess.get_file_as_string(DIR + "chosen") if FileAccess.file_exists(DIR + "chosen") else ""

# --- fetching ----------------------------------------------------------------------
func begin(p: String) -> void:
	if by_hand or new_.is_empty(): return
	plan = p; _put(DIR + "chosen", new_.version)
	if state == READY: _here(); return
	if state != LOADING: state = LOADING; tries = 0; last_fail = ""; turned.emit(); _next()
	else: turned.emit()

func later() -> void:
	plan = ""; for f in ["chosen", "tried"]: DirAccess.remove_absolute(DIR + f)
	if state == LOADING: _drop()
	if state == LOADING or state == STUCK: state = FOUND
	turned.emit()

func _drop() -> void: turn += 1; http.cancel_request(); busy = false
func _have() -> int:
	var f := FileAccess.open(_part(), FileAccess.READ); return f.get_length() if f else 0

func share() -> float: return clampf((got + ahead) / maxf(1.0, new_.get("size", 1)), 0, 1) if state == LOADING else (1.0 if state == READY else 0.0)

func _next() -> void:
	if busy or resting or state != LOADING: return
	busy = true; await _off(func(): return _have(), func(n): got = n); busy = false; ahead = 0.0
	if state != LOADING: return
	if got > new_.size: DirAccess.remove_absolute(_part()); got = 0
	if got == new_.size: _check(); return
	busy = true; still = 0.0; seen = 0; http.timeout = 0.0; var a := got; var b := mini(got + (SMALL if _gently() else PIECE), new_.size) - 1
	if http.request(files + "/Giantwake-Setup.exe", ["Range: bytes=%d-%d" % [a, b]]) != OK: busy = false; _again("No connection."); return
	turn += 1; var me := turn; var r: Array = await http.request_completed; if me != turn: return
	if state != LOADING: busy = false; return
	var body: PackedByteArray = r[3]; ahead = 0.0
	if r[0] != OK or r[1] != 206 or body.size() != b - a + 1: busy = false; _again("No connection." if r[0] != OK else Words.t("The download page answered %d.") % r[1]); return
	# to the disk on another thread: the game is being played
	var ok := [false]; var p := _part(); await _off(func(): return _store(p, a, body), func(v): ok[0] = v); busy = false
	if not ok[0]: _again("The disk may be full."); return
	tries = 0
	if _gently(): resting = true; await get_tree().create_timer(.4, true, false, true).timeout; resting = false
	_next()

## the player is on the road: the network, the disk and the processor belong to the game first
func _gently() -> bool: return Game.main != null and is_instance_valid(Game.main) and Game.main.menu != null and Game.main.playing()
var resting := false

## anything that touches the big file happens on a thread of its own. Only opening it can take a tenth of a second or more, when a virus scanner
## reads all of it first: that must never hold up the picture, nor the threads the engine draws with
func _off(work: Callable, then: Callable) -> void:
	var t := Thread.new(); t.start(work, Thread.PRIORITY_LOW)
	while t.is_alive(): await get_tree().process_frame
	then.call(t.wait_to_finish())

static func _store(p: String, at: int, b: PackedByteArray) -> bool:
	var f := FileAccess.open(p, FileAccess.READ_WRITE if at > 0 else FileAccess.WRITE)
	if f == null or f.get_length() != at: return false
	f.seek_end(); var ok := f.store_buffer(b); f.flush(); ok = ok and f.get_error() == OK and f.get_length() == at + b.size(); f.close(); return ok

func _again(why: String) -> void:
	last_fail = why; tries += 1; ahead = 0.0
	if tries > 6: state = STUCK; turned.emit(); look_in = minf(look_in, 600.0) if plan == "" else look_in; return
	await get_tree().create_timer(minf(30.0, .5 * pow(2.0, tries)), true, false, true).timeout; _next()

func _check() -> void:
	busy = true; var fine := await _right(_part()); busy = false
	if state != LOADING: return
	if not fine or DirAccess.rename_absolute(_part(), _whole()) != OK:
		DirAccess.remove_absolute(_part()); got = 0; _again("What arrived was damaged."); return
	state = READY; turned.emit(); _here()

func _right(p: String) -> bool:
	var ok := [false]; var size: int = new_.size; var sha: String = new_.sha256
	await _off(func(): return _same(p, size, sha), func(v): ok[0] = v); return ok[0]
static func _same(p: String, size: int, sha: String) -> bool:
	var f := FileAccess.open(p, FileAccess.READ); if f == null or f.get_length() != size: return false
	var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256)
	while f.get_position() < size: h.update(f.get_buffer(mini(SMALL, size - f.get_position()))); OS.delay_msec(3)      # a breath between mouthfuls
	return h.finish().hex_encode() == sha

## it is here. "Now" holds only while the player is still looking at that page; whoever has gone back to playing is not thrown out.
func _here() -> void:
	if Game.has("fetch"): _install(false); get_tree().quit(); return
	if plan == "now":
		if Game.main and Game.main.menu and Game.main.menu.page == "update": Game.main.quit()
		else: plan = "close"; told = false

# --- putting it in -------------------------------------------------------------------
## the last thing the game does, however it is left
func _exit_tree() -> void:
	if gone or Game.has("fetch") or http == null: return
	if state == READY and plan != "": _install(plan == "now")
	elif state == LOADING and plan != "":      # the rest comes in the background: the same game without a window
		gone = true; DirAccess.remove_absolute(STOP); _put(DIR + "job", JSON.stringify(new_)); _put(ALIVE, "")
		var a := ["--headless", "--audio-driver", "Dummy", "--", "--fetch"]; if feed != FEED: a.append("--feed=" + feed)
		_start(OS.get_executable_path(), a)

func _install(back: bool) -> void:
	gone = true; if back: _put(DIR + "tried", new_.version)
	_start(ProjectSettings.globalize_path(_whole()), ["/UPDATE", "/RUN"] if back else ["/S", "/UPDATE"])
func _start(exe: String, a: Array) -> void:
	ran.append([exe, a]); if starts(): OS.create_process(exe, PackedStringArray(a))
## the copy that fetches after closing counts as a test (it must not touch a journey), but it does start the installer
func starts() -> bool: return Game.has("fetch") or not Game.testing

## the game without a window, after the player has left: fetch the rest, start the installer, go. An hour is enough.
func _after() -> void:
	Engine.max_fps = 30
	var d := _read(FileAccess.get_file_as_bytes(DIR + "job")) if FileAccess.file_exists(DIR + "job") else {}
	if d.is_empty() or not newer(d.version, mine()): get_tree().quit(); return
	new_ = d; files = feed.get_base_dir() if feed != FEED else HOME + "/download/v" + d.version; begin("close")
	for i in 3600:
		_put(ALIVE, ""); await get_tree().create_timer(1.0).timeout
		if FileAccess.file_exists(STOP) or state == STUCK: break
	DirAccess.remove_absolute(ALIVE); DirAccess.remove_absolute(STOP); get_tree().quit()

# --- telling ---------------------------------------------------------------------------
func _may_tell() -> bool:
	var m: Node = Game.main; if m == null or not is_instance_valid(m) or m.menu == null or m.hud == null: return false
	if m.menu.page == "title": return m.hud.black.modulate.a < .05
	return m.playing() and not m.hud.cine and m.hud.hint_id == ""

func _tell() -> void:
	var here: bool = Game.main.menu.page == "title"
	if state == READY and plan == "close": show_toast(Words.t("Giantwake %s is ready") % new_.version, "It goes in when you close the game.")
	elif here: show_toast(Words.t("Giantwake %s is out") % new_.version, "Choose “Update” in this menu.")
	else: show_toast(Words.t("Giantwake %s is out") % new_.version, "{pause} then “Update”, whenever it suits you.")

## a small card in the top right corner. It never takes the controls.
func show_toast(a: String, b: String, secs := 9.0) -> void:
	if layer == null: layer = CanvasLayer.new(); layer.layer = 12; add_child(layer)
	if is_instance_valid(toast): toast.queue_free()
	var ctl: Controls = Game.main.ctl
	var p := PanelContainer.new(); p.theme = Ui.theme(); var s := Ui.box(Color(.04, .048, .056, .93), 18, 4); s.content_margin_left = 24; s.content_margin_right = 28; s.border_width_left = 4; s.border_color = Ui.AMBER; p.add_theme_stylebox_override("panel", s); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new(); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(Ui.label(a, 30, Ui.PALE, 2)); p.add_child(v)
	var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_theme_constant_override("separation", 10); v.add_child(h)
	b = Words.t(b); if b.begins_with("{"): h.add_child(Ui.Glyph.new(b.get_slice("}", 0).trim_prefix("{"), ctl, 30)); b = b.get_slice("}", 1).strip_edges()
	h.add_child(Ui.label(b, 24, Color(Ui.PALE, .85)))
	toast = p; layer.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); p.grow_horizontal = Control.GROW_DIRECTION_BEGIN; p.offset_right = -40; p.offset_left = -40; p.offset_top = 40
	p.modulate.a = 0.0; Sound.play("ui_open", Vector3.INF, -8)
	var tw := p.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS); tw.tween_property(p, "modulate:a", 1.0, .35); tw.tween_interval(secs); tw.tween_property(p, "modulate:a", 0.0, .8); tw.tween_callback(p.queue_free)

## the first start after an update says so, once
func welcome() -> void:
	var was: String = Game.set_.version; if was == mine() or http == null: return
	Game.set_.version = mine(); Game.save_options()
	if FileAccess.file_exists(DIR + "tried"): DirAccess.remove_absolute(DIR + "tried")
	if is_version(was) and newer(mine(), was): await get_tree().create_timer(3.0).timeout; show_toast(Words.t("Updated to %s") % mine(), "Your journey is as you left it.", 6.0)
## "Update now" was chosen and yet this is the old version
func missed() -> bool: return FileAccess.file_exists(DIR + "tried")
