extends "res://tests/base.gd"
## New versions: found, fetched piece by piece, checked, put in; and every way it can go wrong. tools/test.sh update
const PORT := 18473
var d := ""
var srv := 0
var u: Node
func mood(s: String) -> void: var f := FileAccess.open(d + "/mood", FileAccess.WRITE); f.store_string(s); f.close()
func serve(v: String, kb := "") -> void:
	if srv: OS.kill(srv); await wait(.3)
	var a := [ProjectSettings.globalize_path("res://").path_join("../tools/serve_update.py"), d + "/setup.exe", v, str(PORT)]; if kb != "": a.append(kb)
	srv = OS.create_process("python3", a); await wait(1.2)
func wait(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0: await get_tree().process_frame
func until(f: Callable, s := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		if f.call(): return true
		await get_tree().process_frame
	return false
func fresh() -> void:
	if u: u.gone = true; u.queue_free(); await wait(.05)
	u = load("res://scripts/updates.gd").new(); u.look_in = 1e9; add_child(u); u.look_in = 1e9
func wipe() -> void: for f in DirAccess.get_files_at(u.DIR): DirAccess.remove_absolute(u.DIR + f)
func run() -> void:
	d = OS.get_user_data_dir() + "/page"; DirAccess.make_dir_recursive_absolute(d)
	var b := PackedByteArray(); b.resize(20 * 1024 * 1024 + 777); for i in range(0, b.size(), 4096): b[i] = (i / 4096 * 7 + 3) % 251
	var f := FileAccess.open(d + "/setup.exe", FileAccess.WRITE); f.store_buffer(b); f.close(); mood("")
	Game.opts["feed"] = "http://127.0.0.1:%d/latest.json" % PORT
	await serve("99.0.0"); await fresh(); wipe()
	check(u.newer("1.10.0", "1.9.9") and not u.newer("1.2.0", "1.2.0") and not u.newer("1.1.9", "1.2.0"), "versions compare as numbers")
	check(not u.is_version("1.2") and not u.is_version("../../x") and not u.is_version("1.2.-3") and not u.is_version(3) and u.is_version("10.2.33"), "only three numbers are a version")
	var ok := {"version": "2.0.0", "size": 5000, "sha256": "a".repeat(64)}
	for bad in [{"version": "2.0.0/../x"}, {"size": "x"}, {"size": -4}, {"sha256": "zz"}, {"sha256": "g".repeat(64)}]: check(u._read(JSON.stringify(ok.merged(bad, true)).to_utf8_buffer()).is_empty(), "refused: %s" % bad)
	check(u._read(JSON.stringify(ok).to_utf8_buffer()).size() == 4, "a right answer is read")
	for md in ["off", "junk"]: mood(md); await u.look(); check(u.state == u.NONE and not u.busy, "page %s: nothing said" % md)
	check(u.look_in < 100.0 and u.misses == 2, "no answer: it asks again soon, not in hours: %.0f s" % u.look_in)
	mood("off"); u.misses = 0; u.look_in = 0.0; await until(func(): return u.misses == 1); check(u.state == u.NONE and u.look_in > 10.0 and u.look_in < 21.0, "missed at the start: again in %.0f s" % u.look_in); mood(""); u.look_in = .1; check(await until(func(): return u.state == u.FOUND) and u.misses == 0, "and then it is found by itself"); u.look_in = 1e9; u.state = u.NONE
	mood(""); await u.look(); check(u.state == u.FOUND and u.new_.version == "99.0.0", "a newer version is found"); check(u._have() == 0, "nothing is fetched unasked")
	# fetched while playing, goes in when the game is closed
	u.begin("close"); check(await until(func(): return u.state == u.READY), "fetched: %s" % u.last_fail); check(FileAccess.get_sha256(u._whole()) == u.new_.sha256, "whole and right")
	u._exit_tree(); check(u.ran.size() == 1 and u.ran[0][0].ends_with("Giantwake-99.0.0.exe") and u.ran[0][1] == ["/S", "/UPDATE"], "put in quietly on closing: %s" % str(u.ran))
	# it did not go in: the next start still has it
	await fresh(); await u.look(); check(u.state == u.READY and u.plan == "close", "still there at the next start")
	check(not u.starts(), "a test starts nothing"); Game.opts["fetch"] = ""; check(u.starts(), "the copy that fetches after closing starts the installer"); Game.opts.erase("fetch")
	u.begin("now"); check(u.plan == "close" and u.ran.is_empty(), "back in play: 'now' waits for closing")
	u.later(); u._exit_tree(); check(u.ran.is_empty(), "not now: closing puts nothing in")
	# damaged, cut off, no connection
	await fresh(); wipe(); await u.look(); mood("bad"); u.begin("close"); check(await until(func(): return u.last_fail.begins_with("What arrived")), "damage is seen"); check(not FileAccess.file_exists(u._whole()), "and never kept"); mood(""); check(await until(func(): return u.state == u.READY), "and it is fetched again")
	await fresh(); wipe(); await u.look(); mood("short"); u.begin("close"); check(await until(func(): return u.last_fail != ""), "a cut connection is seen"); mood(""); check(await until(func(): return u.state == u.READY), "and it goes on")
	await fresh(); wipe(); await u.look(); mood("off"); u.tries = 0; u.begin("close"); u.tries = 6; check(await until(func(): return u.state == u.STUCK), "no connection: it says so"); mood(""); u.begin("close"); check(await until(func(): return u.state == u.READY), "try again works")
	# closed halfway: the copy without a window takes over, from where it was
	await serve("99.0.0", "9000"); await fresh(); wipe(); await u.look(); u.begin("close"); check(await until(func(): return u._have() > 0), "a piece is on the disk"); u._exit_tree()
	check(u.ran.size() == 1 and "--fetch" in u.ran[0][1] and FileAccess.file_exists(u.DIR + "job"), "closing halfway hands it on: %s" % str(u.ran)); var had: int = u._have(); u.gone = true
	u.later(); await serve("99.0.0"); await fresh(); check(FileAccess.file_exists(u.STOP), "a new start calls it back"); await u.look(); check(u.got >= had and had > 0, "and keeps what is here: %d" % had)
	u.begin("close"); check(await until(func(): return u.state == u.READY), "finished from there")
	# an old version's leavings
	var o := FileAccess.open(u.DIR + "Giantwake-0.9.0.exe", FileAccess.WRITE); o.store_string("x"); o.close(); u._tidy(); check(not FileAccess.file_exists(u.DIR + "Giantwake-0.9.0.exe") and FileAccess.file_exists(u.DIR + "Giantwake-99.0.0.exe"), "old files are cleared away")
	# option: by itself, or never
	Game.set_.updates = "auto"; await fresh(); wipe(); await u.look(); check(await until(func(): return u.state == u.READY) and u.plan == "close", "by itself")
	Game.set_.updates = "off"; await fresh(); u.look_in = 0.0; await wait(.5); check(u.state == u.NONE, "do not look: it does not"); Game.set_.updates = "ask"
	await serve("0.0.1"); await fresh(); await u.look(); check(u.state == u.NONE, "an older version is no news")
	wipe(); u.gone = true; OS.kill(srv)
