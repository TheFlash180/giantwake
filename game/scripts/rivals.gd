class_name Rivals
extends RefCounted
## Friends' rides: a friend's best runs ride along as a second ghost. Nothing goes over a network. The folder "rides" holds <MINE>, written for
## sending on by hand, and whatever friends' files were put next to it; a friend is called what the file is called.
## Such a file comes from outside, so nothing in it is believed before it is checked.

const DIR := "user://rides/"
const MINE := "my rides.json"
const MOST := 12                 # friends
const SIZE := 3000000            # bytes in a file
var friends := []                # {name, runs: {i: [seconds, PackedFloat32Array]}}
var refused := []                # files that make no sense
var runs: Runs

func _init(r: Runs) -> void: runs = r; read()

func read() -> void:
	friends.clear(); refused.clear(); var d := DirAccess.open(DIR)
	if d == null: return
	var names := d.get_files(); names.sort()
	for n in names:
		if n == MINE or not n.to_lower().ends_with(".json") or friends.size() >= MOST: continue
		var got := _file(DIR + n)
		if got.is_empty(): refused.append(n)
		else: friends.append({name = _clean(n.get_basename()), runs = got})

## a name for the screen: short, and without anything that is no letter
static func _clean(n: String) -> String:
	var o := ""; for c in n: o += c if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127 else ""
	o = o.strip_edges(); return (o.left(18).strip_edges() if o != "" else "A friend")

func _file(p: String) -> Dictionary:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null or f.get_length() > SIZE or f.get_length() < 2: return {}
	var j := JSON.new()
	if j.parse(f.get_buffer(f.get_length()).get_string_from_utf8()) != OK or not j.data is Dictionary or not j.data.get("rides") is Dictionary: return {}
	var o := {}
	for i in runs.list.size():
		var q: Variant = j.data.rides.get(Story.RUNS[i][0])
		if q is Array and q.size() == 2 and q[0] is float and q[1] is Array:
			var line := _line(i, q[0], q[1])
			if line.size(): o[i] = [snappedf(q[0], .01), line]
	return o

## ten places a second from the first hoop to the last, or nothing
func _line(i: int, tm: float, a: Array) -> PackedFloat32Array:
	var no := PackedFloat32Array(); var r: Dictionary = runs.list[i]
	if not is_finite(tm) or tm < r.len / 90.0 or tm > 1800.0 or a.size() < 30 or a.size() % 3 or absf(a.size() / 30.0 - tm) > 1.5: return no
	for x in a: if not x is float or not is_finite(x) or absf(x) > 4000.0: return no
	var line := PackedFloat32Array(a); var e := line.size() - 3
	if Vector2(line[0] - r.pts[0].x, line[2] - r.pts[0].z).length() > 40.0 or Vector2(line[e] - r.pts[-1].x, line[e + 2] - r.pts[-1].z).length() > 60.0: return no
	return line

## my own best rides, to send on. False: none yet, or it could not be written
func write() -> bool:
	var o := {}
	for i in runs.list.size():
		var k := "run%d" % i
		if Game.S.times.has(k) and Game.S.ghosts.has(k) and _line(i, Game.S.times[k], Game.S.ghosts[k]).size(): o[Story.RUNS[i][0]] = [Game.S.times[k], Game.S.ghosts[k]]
	if o.is_empty(): return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR)); var f := FileAccess.open(DIR + MINE, FileAccess.WRITE)
	if f == null: return false
	var ok := f.store_string(JSON.stringify({"game": "Giantwake", "rides": o})); f.close(); return ok

func folder() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	if not Game.testing: OS.shell_open(ProjectSettings.globalize_path(DIR))

## who rides along: the slowest friend who is still faster than <tm>; if none is, the fastest; before a first ride, the slowest. {} if nobody has ridden this run
func ahead(i: int, tm: float) -> Dictionary:
	var l := friends.filter(func(f): return f.runs.has(i)).map(func(f): return {name = f.name, time = f.runs[i][0], line = f.runs[i][1]})
	if l.is_empty(): return {}
	l.sort_custom(func(a, b): return a.time < b.time); var pick: Dictionary = l[-1 if tm <= 0.0 else 0]
	if tm > 0.0: for q in l: if q.time < tm: pick = q
	return pick
