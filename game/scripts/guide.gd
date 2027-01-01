class_name Guide
extends Node
## Sees when somebody gets no further, and says again what was said once. Each lesson of the game shows a single time, and who missed it then
## had nothing to go by. It also keeps a diary of the steps taken, for speed.txt: where people stop is what nobody can see from here.

const AFTER := [110.0, 280.0, 580.0]      # seconds of play without a step
const STILL := 20.0                       # standing longer than this is a pause, not trouble
const MOST := 120                         # lines in the diary
var main: Node
var since := 0.0                          # seconds without a step
var said := 0
var tumbles := 0                          # falls off a giant since the last step
var diary: Array[String] = []
var last := ""                            # what it said last: a lesson's name
var _have := {}
var _lamps := {}
var _t := 0.0
var _still := 0.0
var _o := Vector3.ZERO
var _top := -1e9

func _init(m: Node) -> void: main = m; name = "Guide"

func _process(dt: float) -> void:
	if not main.playing() or main.hud.cine: return
	_t += dt
	if _t < .5: return
	var d := _t; _t = 0.0; var p: Player = main.pl; var o := p.global_position
	_still = _still + d if o.distance_to(_o) < .3 and p.ride == null or p.ride and p.vel.length() < .5 else 0.0; _o = o
	if p.ride and p.ride.giant: _top = o.y if p.grounded else maxf(_top, o.y)
	elif p.grounded and _top > -1e8: if _top - o.y > 13.0: tumbles += 1
	if p.grounded and p.ride == null: _top = -1e9
	if _steps() or main.runs.on >= 0: since = 0.0; said = 0; tumbles = 0; return
	if _still > STILL or main.finale.on or Game.S.awake.size() >= Game.ORDER.size(): return
	since += d
	if said < AFTER.size() and since > AFTER[said] and main.hud.hint_id == "": said += 1; help()

## has anything been reached since the last look?
func _steps() -> bool:
	var S: Dictionary = Game.S; var first := _have.is_empty(); var new: Array[String] = []; var hits := 0
	for k in ["met", "clamps", "awake", "stones", "sparks"]:
		for x in S[k]:
			var key := "%s %s" % [k, x]
			if _have.has(key): continue
			_have[key] = true; if not first: new.append({"met": "saw %s", "clamps": "clamp loose: %s", "awake": "awake: %s", "stones": "read %s", "sparks": "spark %s"}[k] % x)
	for k in S.times: if _have.get(k, 1e9) > S.times[k]: _have[k] = S.times[k]; if not first: new.append("time in %s: %.1f s" % [k, S.times[k]])
	for l: Level in main.levels.values(): for c in l.clamps: hits += c.hits
	var more: bool = hits > _have.get("hits", 0); _have.hits = hits; if first: _have.begun = true
	var at := str(S.at); if S.at.size() == 2 and not _lamps.has(at): _lamps[at] = true; if not first: new.append("lamp %s" % (S.at[1] if S.at[1] is String else "at stone %d" % S.at[1]))
	for w in new: _write(w)
	return more or new.size() > 0

func _write(w: String) -> void:
	if diary.size() >= MOST: return
	var t := int(Game.S.played); var l := "%3d:%02d   %s" % [t / 60, t % 60, w]
	if since > 60.0: l += "   (%d s since the step before%s%s)" % [since, ", %d falls" % tumbles if tumbles else "", ", help given: %d" % said if said else ""]; since = 0.0
	diary.append(l)

## what fits here, said once more
func help() -> void:
	last = which()
	if Game.set_.hints: main.hud.note(main.goal_text()); main.hud.say_hint(last, 10.0)
	if diary.size() < MOST: var o: Vector3 = main.pl.global_position; diary.append("        no step for %d s, %s at %d %d %d: told “%s”" % [since, main.gauge.where(), o.x, o.y, o.z, last])

func which() -> String:
	var p: Player = main.pl; var o := p.global_position
	for id in main.levels:
		if Game.is_awake(id): continue
		var l: Level = main.levels[id]
		if p.ride and p.ride.giant in l.bodies:
			for c in l.clamps: if c.hits < 3 and o.distance_to(l.world_at(c.g, c.t, c.on).origin) < 16.0: return c.lesson()
			return "clamps" if l.left() else "heart"
	if p.ride == null and tumbles >= 2 and p.perch_on: return "recall"
	for id in main.levels:
		if not Game.is_awake(id) and p.ride == null and main.giants[id].pos.distance_to(o) < 130.0: return "climb"
	return "lost"

func text() -> String: return "" if diary.is_empty() else "\nThe journey, step by step (minutes of play; no names, no files)\n" + "\n".join(diary) + "\n"
