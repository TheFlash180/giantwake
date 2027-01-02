extends Node3D
## Puts the game together: loads the valley, runs the title, the journey and the end.

var ctl: Controls
var feel: Feel
var cam: CamRig
var pl: Player
var burr: Burr
var hud: Hud
var menu: Menu
var gfx: Gfx
var fx: Fx
var weather: Weather
var runs: Runs
var valley: Valley
var yard: Yard
var gauge: Gauge
var guide: Guide
var trouble: Trouble
var rest: Rest
var finale: Finale
var way: Way
var life: Life
var photo_on := false
var phase := "load"               # load, title, intro, play, end, leave
var levels := {}
var giants := {}
var clock := 0.0
var talk := {}                    # the waystone being read
var tune_t := 0.0
var skip_ok := false
var hinted := {}
var fall_top := -1e9
var held_t := 0.0

const BODIES := {  # one body, or several in a line: [model, metres behind the first]
	"marrow": [["marrow", 0.0]],
	"thresher": [["thresher_head", 0.0], ["thresher_mid", 34.0], ["thresher_mid", 68.0], ["thresher_tail", 102.0]],
	"heron": [["heron", 0.0]], "wether": [["wether", 0.0]], "widow": [["widow", 0.0]],
}

const WAY := Vector3(.83, 0, -.55)    # out of the hollow, where Burr wakes

func _ready() -> void:
	if Game.place == "works" and not self is Works: get_tree().change_scene_to_file.call_deferred("res://scenes/works.tscn"); return
	if Game.has("fetch"): return      # no window and nobody here: only the rest of an update is being fetched
	Game.main = self; Game.player = null; Engine.time_scale = 1.0; get_tree().paused = false
	var boot := Boot.new(); add_child(boot); await get_tree().process_frame
	if MapView.tex == null: MapView.tex = load("res://assets/ui/map.webp")
	var t := Time.get_ticks_msec(); var w := World.new(); w.name = "World"; add_child(w); w.progress.connect(boot.to); await w.build()
	if Game.testing: print("world ms ", Time.get_ticks_msec() - t)
	fx = Fx.new(); add_child(fx); weather = Weather.new(w); weather.main = self; add_child(weather); weather.set_process(not Game.has("shot") and not Game.has("bake")); w.set_mood(World.MOODS[Game.opt("mood", "still")])
	for k in ["grow", "wet", "wind", "snow"]: if Game.has(k): RenderingServer.global_shader_parameter_set("g_" + k, float(Game.opt(k)))
	await _giants(boot)
	ctl = Controls.new(); add_child(ctl); pl = Player.new(); pl.ctl = ctl; add_child(pl); cam = CamRig.new(pl, ctl); add_child(cam); feel = Feel.new(pl, ctl); add_child(feel); burr = Burr.new(pl); pl.add_child(burr); add_child(BurrSound.new(self))
	hud = Hud.new(self); add_child(hud); menu = Menu.new(self); add_child(menu); runs = Runs.new(self); add_child(runs); yard = Yard.new(self); add_child(yard); valley = Valley.new(self); add_child(valley); rest = Rest.new(self); add_child(rest); finale = Finale.new(self); add_child(finale); way = Way.new(self); add_child(way); life = Life.new(self); add_child(life)
	for id in Game.ORDER:
		if not giants.has(id): continue
		var b: Array[Giant] = []; for g: Giant in giants.values(): if (g == giants[id] or g.leader == giants[id]) and not g in b: b.append(g)
		if Game.has("shot") and not Game.has("levels") or Game.has("bake"): continue
		var lv := Level.new(id, self, b); levels[id] = lv; add_child(lv)
		for g in b: g.place((giants[id] as Giant).s - g.lag)
	yard.lifts.build()
	gfx = Gfx.new(); gfx.main = self; add_child(gfx); gauge = Gauge.new(self); add_child(gauge); guide = Guide.new(self); add_child(guide); apply_play(); apply_gifts(); apply_paint(); boot.to(.87); await get_tree().process_frame
	pl.put(ground(w.start.x, w.start.y, 1.0), WAY); pl.set_perch(pl.global_transform, null)
	Game.changed.connect(_changed); pl.hearts.changed.connect(func(by: int): _heart(by)); pl.hearts.out.connect(_spent); pl.recalled.connect(func(): pl.hearts.fill(); _was_on = pl.ride != null; if not runs.fair: runs.drop_climb())
	if Game.has("test"): boot.queue_free(); phase = "play"; add_child(load("res://tests/%s.gd" % Game.opt("test")).new()); return
	if Game.has("bake"): boot.queue_free(); _bake(); return
	if Game.has("shot"): boot.queue_free(); phase = "play"; hud.visible = Game.has("hud"); _shot(); return
	if DisplayServer.get_name() != "headless": await Warm.up(self, boot)
	trouble = Trouble.new(self); add_child(trouble); title(); boot.go()
	if Game.straight: Game.straight = false; begin()
	if Game.has("proof"): add_child(load("res://scripts/proof.gd").new(self))
	if Game.has("film"): boot.queue_free(); hud.black.visible = false; add_child(load("res://tests/film.gd").new())

func ground(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, Game.world.height(x, z) + up, z)

func _giants(boot: Boot) -> void:
	var only := Game.opt("giants").split(",") if Game.has("giants") else PackedStringArray(); var spots := {"marrow": 260.0, "thresher": 700.0, "heron": 300.0, "wether": 600.0, "widow": 400.0}
	for id in BODIES:
		if only.size() and not id in only: continue
		var first: Giant = null; var i := 0
		for b in BODIES[id]:
			if not ResourceLoader.exists("res://assets/models/%s.glb" % b[0]): continue
			var g := Giant.new(b[0]); add_child(g); g.set_route(Game.world.routes[id])
			g.rise = float(Game.opt("rise", "0")); g.speed = g.top_speed * float(Game.opt("walk", "0"))
			if first: g.leader = first; g.lag = b[1]
			else: first = g
			g.place((float(Game.opt("s")) if Game.has("s") else spots[id]) - b[1])
			var key: String = b[0] if not giants.has(b[0]) else "%s%d" % [b[0], i]
			giants[key] = g; i += 1
			boot.to(.77 + .01 * giants.size()); await get_tree().process_frame
		if first: giants[id] = first

## Alt-Tab, or a click outside the window: the game waits
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and not Game.testing and not Game.has("proof") and menu and playing(): menu.open("pause")

# --- the title -----------------------------------------------------------------------
func title() -> void:
	phase = "title"; pl.frozen = true; hud.hidden = true; cam.held = _title_cam; Sound.tune("menu", 2.0); hud.black.modulate.a = 1.0; hud.fade(0.0, 2.5); menu.open("title"); weather.mist(not Game.started()); Updates.welcome()

## the speed test, from the title only: nothing of a journey is touched
var bench: Bench
var benched := []
var bench_text := ""
func speed_test() -> void:
	if bench or phase != "title": return
	bench = Bench.new(self); if Game.testing: bench.hurry = .03
	add_child(bench); menu._build(); var ok: bool = await bench.run(); benched = bench.short if ok else []; bench_text = bench.out; bench.queue_free(); bench = null
	if menu.page == "bench": menu._build()

var title_at := [.12, 138.0, 2.4, 23.0]      # how far round from Marrow's nose, how far off, how high over the grass, how high it looks
## the first thing anyone sees: Marrow's face, from down in the grass, swaying a little
var title_y := -1e4
func _title_cam(c: Camera3D, dt: float) -> void:
	var g: Giant = giants.get("marrow"); var o := g.pos if g else ground(0, 500); var up_ := g.rise if g else 0.0; var nose := -g.hull.now.basis.z if g else Vector3.RIGHT; var r: float = title_at[1] + up_ * 25.0
	var a: float = atan2(nose.x, nose.z) - title_at[0] - .08 * sin(clock * .06); var p := o + Vector3(sin(a) * r, 0, cos(a) * r); var w := Game.world; var wood: float = w.flora.canopy(p.x, p.z) if w.flora and up_ > .1 else 0.0
	title_y = lerpf(title_y, maxf(w.height(p.x, p.z), w.surface(p)) + title_at[2] + up_ * 3.0 + smoothstep(.05, .5, wood) * 15.0, 1.0 - exp(-1.2 * dt)) if title_y > -999.0 else maxf(w.height(p.x, p.z), w.surface(p)) + title_at[2] + up_ * 3.0
	p.y = maxf(title_y, maxf(w.height(p.x, p.z), w.surface(p)) + 1.0)      # an awake Marrow walks: over the lake, and over the trees on its way
	c.fov = 46; c.look_at_from_position(p, o + Vector3(0, title_at[3] + up_ * 12.0, 0) + Vector3(cos(a), 0, -sin(a)) * -.34 * r)

func begin(_x := false) -> void:
	if phase != "title": return
	phase = "intro"; menu.close(); Sound.tune("", 2.0); await hud.fade(1.0, 1.0).finished
	if Game.started(): weather.mist(false); _resume()
	else: await _intro()
	phase = "play"; pl.frozen = false; cam.held = Callable(); cam.snap(); hud.hidden = false; hud.cinema(false); hud.fade(0.0, 1.2); retune(); Game.dirty = true; _was_on = pl.ride != null
	if finale.ready_to_go() and not Game.S.ended: hud.note("The Round", "The five are waiting. Choose it on the map")
	if not Game.started(): hint("move", 1.0)
	elif Game.S.played > 60.0: hinted.move = true; hinted.jump = true; hinted.roll = true
	if Game.S.met.size(): hud.note(goal_text())

func _resume() -> void:
	var at: Array = Game.S.at
	if at.size() == 2:
		if at[0] == "stone": var s: Dictionary = valley.stones[clampi(int(at[1]), 0, valley.stones.size() - 1)]; pl.put(s.at + s.f * 2.6 + Vector3.UP, -s.f); pl.set_perch(pl.global_transform, null); return
		if levels.has(at[0]):
			for q in levels[at[0]].perches: if q.key == at[1]: pl.set_perch(levels[at[0]].world_at(q.g, q.t), q.g.hull); pl.go_perch(); return
	pl.put(ground(Game.world.start.x, Game.world.start.y, 1.0), WAY)

## Marrow is not shown yet: two horns in the mist, then a foot
var shape_t := 0.0
func _shape(c: Camera3D, _d: float) -> void:
	var g: Giant = giants.get("marrow"); var k := clock - shape_t; if g == null: return
	if k < 5.0: var t := g.hull.now; var at := t * Vector3(104.0 - k * .8, 0, -158); at.y = Game.world.height(at.x, at.z) + 3.0; c.fov = 17; c.look_at_from_position(at, t * Vector3(0, 21, -62))
	else: var l: Giant.Leg = g.legs[0]; var out := (l.at - g.pos).slide(Vector3.UP).normalized(); var at := l.at + out * (25.0 - (k - 5.0) * .5) + out.cross(Vector3.UP) * 13.0; at.y = Game.world.height(at.x, at.z) + 1.1; c.fov = 38; c.look_at_from_position(at, l.at + Vector3.UP * 3.2)

func _intro() -> void:
	skip_ok = true; hud.cinema(true); pl.put(ground(Game.world.start.x, Game.world.start.y, .55), WAY); pl.wheel = true; burr.fold = 1.0
	weather.mist(true); cam.held = _shape; shape_t = clock; hud.fade(0.0, 1.6)
	for l in Story.INTRO: hud.speak(l, "", 3.4); await wait(4.6)
	await hud.fade(1.0, .5).finished; weather.mist(false)
	var t0 := clock; cam.held = func(c: Camera3D, _d: float): var k := clock - t0; var a := .585 + k * .06; var o := pl.global_position; c.fov = 40; c.look_at_from_position(o + Vector3(sin(a) * 3.2, .35 + k * .05, -cos(a) * 3.2), o + Vector3.UP * .1)
	hud.fade(0.0, 2.4); Sound.play("bark", pl.global_position, -8, .8); await wait(3.4); pl.wheel = false; Sound.play("unfold"); burr.mood = 1.0; await wait(1.4); Sound.play("bark", Vector3.INF, -6.0); hud.speak(Story.INTRO_BURR, "", 2.8); await wait(3.8); skip_ok = false; hud.hush()

signal never
## waits, unless the player holds the button to skip
func wait(s: float) -> void:
	var t := 0.0
	while t < s:
		if phase == "leave" or not is_inside_tree(): await never      # the scene ends here: the player has left
		await get_tree().process_frame; t += get_process_delta_time()
		if skip_ok and (ctl.held("jump") or ctl.held("use")): held_t += get_process_delta_time()
		else: held_t = 0.0
		if held_t > .7: return

func can_skip() -> bool:
	for l: Level in levels.values(): if l.waking: return l.wt > 2.0
	return skip_ok

func playing() -> bool: return phase == "play" and not menu.is_open() and not photo_on
func quit() -> void:
	Game.dirty = true; Game.save_game(); Game.save_options(); if gauge: gauge.write()
	get_tree().quit()
func restart() -> void:
	if phase == "leave": return
	phase = "leave"; menu.close(); Game.save_game(); Sound.tune("", .5); get_tree().paused = false; await hud.fade(1.0, .5).finished; Sound.cut(); get_tree().reload_current_scene()
## from the first screen to the test rooms of the second world; `restart` there comes back (works.gd)
func to_works() -> void:
	if phase != "title": return
	phase = "leave"; menu.close(); Game.save_game(); Sound.tune("", .5); await hud.fade(1.0, .5).finished; Sound.cut(); Game.place = "works"; get_tree().change_scene_to_file("res://scenes/works.tscn")
## a scene is running: no travelling away from it
func busy() -> bool: return going or finale.on or (rest and rest.sitting) or (yard and yard.fly.size() > 0) or levels.values().any(func(l): return l.waking)
var going := false
func pause_world(on: bool) -> void: get_tree().paused = on

# --- every picture --------------------------------------------------------------------
func _process(dt: float) -> void:
	clock += dt
	if phase != "play" or Game.has("shot"): return
	if not Game.testing:
		if ctl.hit("pause"): menu.open("pause"); return
		if ctl.hit("map"): menu.open("map"); return
		if ctl.hit("photo") and runs.on < 0: photo(true); return
	Game.S.played += dt; Game.dirty = true; tune_t -= dt
	if finale.on: return
	if tune_t < 0.0: tune_t = 1.0; retune(); if int(Game.S.played) % 30 == 0: Game.save_game()
	_teach()
	for id in levels:
		var g: Giant = giants[id]; var d := Vector2(g.pos.x - pl.global_position.x, g.pos.z - pl.global_position.z).length()
		if d < (236.0 if id == "marrow" else 210.0) and not id in Game.S.met and not levels[id].waking and runs.on < 0: _meet(id, g)
		if Game.is_awake(id) and pl.ride and pl.ride.giant in levels[id].bodies and runs.climb == "" and runs.on < 0 and not _was_on: runs.start_climb(id)
	_was_on = pl.ride != null or (_was_on and not pl.grounded)
var _was_on := false

## the first sight of a giant: its name, and a slow look up at it
func _meet(id: String, g: Giant) -> void:
	Game.add("met", id); hud.title(id, Words.t(Story.TITLES[id]) + (Words.t(", walking in its sleep") if g.rise > .5 and not Game.is_awake(id) else ""), 3.5)
	if cam.auto > 0.0 and pl.ride == null: cam.glance = g.pos + Vector3.UP * lerpf(g.rest, g.stand, g.rise); cam.glance_t = 4.4
	if Game.S.awake.is_empty(): get_tree().create_timer(6.0, false).timeout.connect(func(): if playing() and not hud.cine: hud.note(goal_text()))

func _teach() -> void:
	var o := pl.global_position; var S: Dictionary = Game.S
	var past := (o - yard.fallen).dot(WAY)      # the first jump is over a fallen lamp post, the first slope is behind it
	if S.played > 14.0 or past > -7.0: hint("jump", 6.0)
	if S.played > 26.0 or past > 1.5: hint("roll", 9.0)
	if S.played > 70.0 and not pl.wheel and pl.grounded and pl.vel.length() > 8.5 and hud.hint_id == "": hint("sprint", 6.0)
	if pl.wheel and pl.mag: hint("mag", 6.0)
	elif pl.wheel and pl.grounded and pl.vel.length() > 12.0 and hud.hint_id != "roll": hint("speed", 7.0) if ctl.pad else hint("speed_keys", 5.0)
	if pl.ride and not pl.grounded: fall_top = maxf(fall_top, o.y)
	elif pl.ride: fall_top = o.y
	elif pl.grounded:
		if fall_top - o.y > 13.0 and pl.perch_on: hud.prompt("recall", "Back to the last lamp"); held_t += get_process_delta_time(); fall_top = fall_top if held_t <= 9.0 else -1e9; held_t = held_t if held_t <= 9.0 else 0.0
		elif fall_top - o.y <= 13.0: fall_top = -1e9
	for id in levels:
		if Game.is_awake(id): continue
		var lv: Level = levels[id]
		if pl.ride == null and pl.grounded and S.awake.is_empty() and not hinted.has("climb"): for b in lv.bodies: for q in b.legs: if (q.parts[4][0] as MovingPart).now.origin.distance_to(o) < 26.0: hint("climb", 8.0)
		if pl.ride and pl.ride.giant and pl.ride == pl.ride.giant.hull and pl.ride.giant in lv.bodies: if lv.left(): hint("clamps", 6.0)
		elif lv.left() == 0: hint("heart", 6.0)
		if not hinted.has("mite") and pl.ride: for mi: Mite in lv.mites: if mi.alive and mi.at().distance_to(o) < 15.0: hint("mite", 7.0)
		for c in levels[id].clamps: if c.hits < 3 and o.distance_to(levels[id].world_at(c.g, c.t, c.on).origin) < 9.0: hint(c.lesson(), 8.0)
	if pl.aim and not pl.aim.has_meta("pull") and hud.hint_id != "pull" and S.awake.size() == 1: hint("hook", 7.0)
	if Game.is_awake("marrow") and Game.world.depth(o) > -.5 and pl.ride == null: hint("water", 6.0)
	if S.stones.size() == 1: hint("map", 6.0)

func hint(id: String, secs: float) -> void: if not hinted.has(id): hinted[id] = true; hud.say_hint(id, secs)
func prompt(a: String, t: String) -> void: hud.prompt(a, t)

func retune() -> void:
	if phase != "play": return
	for l: Level in levels.values(): if l.waking: return
	if runs.on >= 0 or (finale and finale.on): return
	var near := ""; var best := 260.0
	for id in levels: var g: Giant = giants[id]; var d := Vector2(g.pos.x - pl.global_position.x, g.pos.z - pl.global_position.z).length(); if d < best or (pl.ride and pl.ride.giant in levels[id].bodies): best = d if not pl.ride else 0.0; near = id
	if near != "": Sound.tune(near, 5.0); var l: Level = levels[near]; Sound.drive((.35 + .65 * (1.0 - float(l.left()) / maxf(l.clamps.size(), 1))) if pl.ride and not Game.is_awake(near) else (.6 if pl.ride and pl.vel.length() > 14.0 else 0.0))
	else: Sound.tune("night" if weather.shown.get("stars", 0.0) > .5 else ("valley_green" if Game.S.awake.size() > 1 else "valley_still"), 6.0)

## a short stop, so a hit is felt
func hold(s: float) -> void:
	if Game.testing: return
	Engine.time_scale = .05; await get_tree().create_timer(s, true, false, true).timeout; Engine.time_scale = 1.0

# --- things that change ------------------------------------------------------------------
func apply_play() -> void:
	var o: Dictionary = Game.set_; cam.fov = o.fov; cam.sens = o.sens; cam.pad_sens = o.pad_sens; cam.invert = o.invert; cam.invert_x = o.invert_x; cam.rush = o.rush; cam.tilt = o.tilt; Game.world.env.adjustment_brightness = o.bright; cam.auto = o.assist; pl.steering = o.steer; pl.keep = o.keep; _tops(); cam.shake_scale = o.shake

func _tops() -> void: var k := 1.16 if Game.gift("roll") else 1.0; pl.mag_top = pl.MAG_TOP * k * float(Game.set_.road_speed); pl.open_top = pl.OPEN_TOP * k

func apply_gifts() -> void:
	pl.can_tether = Game.is_awake("marrow"); pl.strong = Game.is_awake("thresher"); pl.can_glide = Game.is_awake("heron"); pl.charge_max = 2.0 if Game.is_awake("wether") else 1.0
	pl.strength = .8 if Game.gift("quick") else 0.0; pl.rope_far = 46.0 if Game.gift("reach") else 34.0; pl.air_hops = 2 if Game.gift("hop") else 1; _tops(); pl.soft = Game.gift("bounce")

func has_paint(i: int) -> bool: var p: Array = Story.PAINTS[i]; return i in Game.S.paints if i == Rest.paint() else Game.S.sparks.size() >= p[3] and (p[4] == 0 or runs.golds() >= p[4])
func try_paint(i: int) -> void: var p: Array = Story.PAINTS[i]; burr.set_paint([Color(p[1]), Color(p[2]), Color("c79a3e") if Game.gift("gold") else Color("2b2c2e"), Color("8a8a84"), Color("8a8a84"), Color("8a8a84"), Color("8a8a84"), Color("8a8a84")])
func apply_paint() -> void: try_paint(clampi(Game.S.paint, 0, Story.PAINTS.size() - 1))
func paint_view(on: bool) -> void:      # the paint page looks Burr in the face; the camera goes back afterwards
	if not on: apply_paint()
	if phase != "play" or on == _posed: return
	_posed = on; var c := cam.cam
	if not on: c.global_transform = _pose; return
	_pose = c.global_transform; burr.show_by(1.0); var o := pl.global_position; var f := (pl.face - pl.up * pl.face.dot(pl.up)).normalized(); var s := f.cross(pl.up); var best := c.global_transform; var far := 0.0
	for a in [.5, -.5, 1.1, -1.1, 0.0]:
		var d: Vector3 = (f * cos(a) + s * sin(a)) * 3.3 + pl.up * .75; var h := pl._ray(o + pl.up * .3, o + d * 1.1); var room: float = o.distance_to(h.position) if h else 9.0
		if room > far + .3: far = room; var at := o + d * minf(1.0, (room - .4) / 3.4); var r: Vector3 = (o - at).cross(pl.up).normalized(); best = Transform3D(Basis.IDENTITY, at).looking_at(o - r * .75 + pl.up * .1, pl.up)
	c.global_transform = best
var _posed := false
var _pose := Transform3D.IDENTITY
func check_paints() -> void:
	for i in Story.PAINTS.size(): if has_paint(i) and not i in Game.S.paints: Game.S.paints.append(i); if i: hud.note("New paint", Story.PAINTS[i][0])

func _changed(what: String) -> void:
	if what == "sparks":
		var n: int = Game.S.sparks.size(); hud.sparks(n); hint("spark", 6.0); check_paints(); apply_gifts()
		for g in Game.GIFTS: if g[0] == n: Sound.play("spark_all"); var gt := Words.t(g[2]); hud.title(gt.get_slice(":", 0).strip_edges(), gt.get_slice(":", 1).strip_edges() if ":" in gt else "", 3.0); apply_paint()

func touched_perch() -> void: hint("recall", 6.0); runs.fair = true

func after_wake(id: String) -> void:
	apply_gifts(); var g: Array = Story.GIFT[id]; Sound.play("medal")
	if id == "widow" and not finale.ready_to_go(): hud.title("The night", "The last road waits for all five", 5.5)
	else: hud.title(g[0], "", 5.5, g[1])
	if Game.S.awake.size() == 1: get_tree().create_timer(16.0, false).timeout.connect(func(): if playing() and not hud.cine and Game.S.awake.size() == 1: hud.note("The other four still sleep", "Two of them walk in their sleep. Only a lit heart wakes a giant."))
	retune(); Game.save_game(); cam.snap()
	if Story.TRY.has(id) and not finale.ready_to_go(): get_tree().create_timer(17.0, false).timeout.connect(func(): if playing() and not hud.cine and runs.on < 0: hud.note(Story.TRY[id][0], Story.TRY[id][1]))
	if finale.ready_to_go(): finale.call_all()
	else: get_tree().create_timer(9.0, false).timeout.connect(func(): if playing() and not hud.cine: hud.note(goal_text()))

func spark_total() -> int:
	var n := valley.spots.size() + life.finds; for l: Level in levels.values(): for g in l.bodies: for k: String in g.marks: if k.begins_with("spark_"): n += 1
	return n

func make_spark(parent: Node3D, t: Transform3D, key: String) -> Dictionary:
	var n := Node3D.new(); n.transform = t; parent.add_child(n); var a := Props.make("spark", _spark_glow()); var b := Props.make("spark_ring"); n.add_child(a); n.add_child(b); a.visibility_range_end = 260; b.visibility_range_end = 90; for q in [a, b]: q.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # they turn with the picture, not with the physics
	valley.turning.append(n)
	return {node = n, key = key}
var _sg: ShaderMaterial
func _spark_glow() -> ShaderMaterial:
	if _sg == null: _sg = Props.glow(Color(1.0, .74, .30), 1.5)
	return _sg

func try_spark(d: Dictionary, o: Vector3) -> bool:
	var at: Vector3 = d.node.global_position
	if at.distance_squared_to(o) > d.get("r2", 2.9): return false
	valley.turning.erase(d.node); d.node.queue_free(); Sound.play("spark"); Fx.burst("shine", at); burr.mood = 1.0; ctl.rumble(.2, .1, .1); Game.add("sparks", d.key); return true

## what to do next, in a line
func goal_text() -> String:
	var S: Dictionary = Game.S
	if finale.on: return "Ride the road to its end"
	for id in levels:
		if Game.is_awake(id) or not id in S.met: continue
		var g: Giant = giants[id]; var on_it: bool = pl.ride != null and pl.ride.giant in levels[id].bodies
		if on_it or S.awake.is_empty() or Vector2(g.pos.x - pl.global_position.x, g.pos.z - pl.global_position.z).length() < 210.0:
			var n: int = levels[id].left(); return Words.t("Climb %s and break its clamps: %d left") % [id.capitalize(), n] if n else Words.t("Wake the heart of %s") % id.capitalize()
	if S.awake.is_empty(): return "Find Marrow, the first giant"
	if S.awake.size() == 5: return "Ride the Round: choose it on the map" if not S.ended else ("Sit a while at the keeper's chair" if Rest.whole(self) and not Rest.paint() in S.paints else "The valley is awake. Ride where you like.")
	if S.awake.size() == 4 and not "widow" in S.awake: return "Climb into the snow and wake Widow"

	return Words.t("Wake the giants, in any order: %d still sleep") % (5 - S.awake.size())

# --- where to go ---------------------------------------------------------------------------
func goals() -> Array:
	var out := []; var o := pl.global_position
	if phase != "play": return out
	if finale and finale.on: return finale.goals()
	if runs.on >= 0: if runs.next < runs.list[runs.on].pts.size(): out.append({at = runs.list[runs.on].pts[runs.next] + Vector3.UP * 3.0, col = Color(1, .7, .3)}); return out
	else: return out
	var on_one := ""
	for id in levels:
		if Game.is_awake(id): continue
		if not (pl.ride and pl.ride.giant in levels[id].bodies) and ((id != "marrow" and not Game.is_awake("marrow")) or (id == "widow" and Game.S.awake.size() < 4)): continue
		var l: Level = levels[id]; var g: Giant = giants[id]; var d := Vector2(g.pos.x - o.x, g.pos.z - o.z).length()
		if pl.ride and pl.ride.giant in l.bodies or (d < 120.0 and o.y > g.pos.y + 12.0):
			on_one = id
			for c in l.clamps: if c.hits < 3: out.append({at = l.world_at(c.g, c.t, c.on).origin + Vector3.UP * 3.2, col = Color(1.0, .45, .25)})
			if l.left() == 0 and l.heart.size(): out.append({at = l.world_at(l.heart.g, l.heart.t).origin + Vector3.UP * 2.0, fill = true})
		elif d < 260.0:
			var best := 1e9; var at := g.pos
			for b in l.bodies: for q in b.legs: var p: Vector3 = (q.parts[4][0] as MovingPart).now.origin; if not q.up and p.distance_to(o) < best: best = p.distance_to(o); at = p
			out.append({at = at + Vector3.UP * 2.0})
		else: out.append({at = g.pos + Vector3.UP * (g.stand * g.rise + 26.0)})
	if on_one != "": return out.filter(func(m): return m.has("col") or m.has("fill"))
	if Game.S.awake.size() == 1 and yard.try_line(o): out.append({at = yard.posts[0].hook.global_position + Vector3.UP * 3.0, col = Color(.4, .85, 1.0)})      # the first hook, until it has been used
	for s in valley.stones: if not s.read and s.at.distance_to(o) < 130.0: out.append({at = s.at + Vector3.UP * 3.8, col = Ui.PALE})
	return out

func travel_spots() -> Array:
	var out := []; if busy(): return out
	for i in valley.stones.size(): var s: Dictionary = valley.stones[i]; if s.read: out.append({name = Words.t("Waystone %d") % (i + 1), at = s.at, stone = i})
	for id in levels: if Game.is_awake(id): out.append({name = id.capitalize() + "'s heart", at = giants[id].pos, giant = id})
	for i in runs.list.size(): if Game.S.times.has("run%d" % i): out.append({name = runs.list[i].name, at = runs.list[i].pts[0], run = i})      # a ride that was ridden once
	if finale.ready_to_go(): out.append({name = "The Round", at = Vector3(-60, 0, 180), round = true})
	return out

func travel(q: Dictionary) -> void:
	if busy(): return
	if q.has("round"): finale.begin(); return
	going = true; runs.stop(false); pl.frozen = true; await hud.fade(1.0, .35).finished
	if q.has("stone"): var s: Dictionary = valley.stones[q.stone]; pl.put(s.at + s.f * 2.6 + Vector3.UP, -s.f)
	elif q.has("run"): var r: Dictionary = runs.list[q.run]; var b: Vector3 = r.pts[0] - r.dirs[0] * 3.5; pl.put(ground(b.x, b.z, 1.0), r.dirs[0])      # right before its arch
	else: var l: Level = levels[q.giant]; var t: Transform3D = l.world_at(l.gate.g, l.gate.t); pl.put(t.origin + t.basis.z * 3.5 + Vector3.UP, -t.basis.z, l.gate.g.hull); _was_on = true
	pl.set_perch(pl.global_transform, pl.ride); weather.fast = true; pl.frozen = false; going = false; await get_tree().create_timer(.2).timeout; hud.fade(0.0, .5)

func _heart(by: int) -> void:
	hud.hearts.show_t = 4.0; hud.hearts.beat = 1.0
	if by < 0: hint("hurt", 7.0)
	else: Sound.play("spark", Vector3.INF, -7, .72); Fx.burst("shine", pl.global_position, pl.up, .7)

## no heart left: a moment of dark, and Burr wakes at the last lamp
func _spent() -> void:
	if going: return
	going = true; pl.frozen = true; burr.mood = -1.0; await hud.fade(1.0, .7).finished
	pl.go_perch(); pl.frozen = false; going = false; await wait(.25); hud.fade(0.0, .7)

func known_sparks() -> Array: return valley.known()

func photo(on: bool) -> void:
	if on: menu.page = ""; menu.stack.clear(); menu.root.visible = false; photo_on = true; pause_world(true); add_child(Photo.new(self))
	else: photo_on = false; pause_world(false); menu._mouse()

# --- for the tools ----------------------------------------------------------------------------
func _shot() -> void:
	# --shot=file.json : a list of pictures, all taken in one run
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(Game.opt("shot")))
	var c := Camera3D.new(); add_child(c); c.far = 7000; c.fov = 62
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for q: Dictionary in list:
		Game.world.set_mood(World.MOODS[q.get("mood", "fair")])
		for k in ["grow", "wet", "wind", "snow"]: RenderingServer.global_shader_parameter_set("g_" + k, float(q.get(k, {"grow": 1.0, "wind": .4}.get(k, 0.0))))
		if q.has("on"):
			var g: Giant = giants[q.on]
			for h: Giant in giants.values():
				if h == g or h.leader == g or (g.leader and h == g.leader) or (g.leader and h.leader == g.leader): h.rise = float(q.get("rise", 1)); h.place(float(q.get("s", 260)) - h.lag)
		c.current = not q.has("play")
		if q.has("put"):    # put=giant:mark or x,z
			var pl_ := pl
			if ":" in String(q.put): var sp := String(q.put).split(":"); var mt: Transform3D = giants[sp[0]].mark(sp[1]); pl.put(mt.origin + Vector3.UP * .8, -mt.basis.z, giants[sp[0]].hull)
			else: var xz := String(q.put).split_floats(","); pl.put(Vector3(xz[0], Game.world.height(xz[0], xz[1]) + .6, xz[1]), Vector3(xz[2], 0, xz[3]) if xz.size() > 3 else Vector3.FORWARD)
		ctl.fake = {}
		for k in ["roll", "jump", "tether"]: if q.has(k): ctl.fake[k] = float(q[k])
		if q.has("move"): var mv := String(q.move).split_floats(","); ctl.fake.move = Vector2(mv[0], mv[1])
		for i in int(q.get("wait", 0)): await get_tree().physics_frame
		var v := String(q.cam).split_floats(","); c.fov = float(q.get("fov", 62))
		if q.has("on"):   # the numbers are measured from a giant
			var t: Transform3D = giants[q.on].hull.now
			c.look_at_from_position(t * Vector3(v[0], v[1], v[2]), t * Vector3(v[3], v[4], v[5]))
			c.position.y = maxf(c.position.y, Game.world.height(c.position.x, c.position.z) + 1.5)
		elif q.has("near"):   # measured from Burr
			var bt := (Game.player as Player).global_transform; c.look_at_from_position(bt * Vector3(v[0], v[1], v[2]), bt * Vector3(v[3], v[4], v[5]))
		else: c.look_at_from_position(Vector3(v[0], Game.world.height(v[0], v[2]) + v[1], v[2]), Vector3(v[3], v[4], v[5]))
		for i in int(q.get("frames", 5)): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(q.out)
	get_tree().quit()

func _bake() -> void:
	# pictures of the three firs, for trees far away
	var vp := SubViewport.new(); vp.size = Vector2i(1536, 712); vp.transparent_bg = true; vp.own_world_3d = true
	vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var f := Game.world.flora; var ms := f.tree_meshes(0); var x := 0.0
	for i in 3:
		var h: float = f.tree_h[i]; var k := 10.0 / h
		var mi := MeshInstance3D.new(); mi.mesh = ms[i]; mi.scale = Vector3.ONE * k; mi.position = Vector3(3.6 + i * 7.2, 0, -20 - i * 40); vp.add_child(mi)
		(ms[i].surface_get_material(0) as ShaderMaterial).set_shader_parameter("baking", 1.0)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 10.2; c.far = 200; c.position = Vector3(10.8, 4.95, 0); vp.add_child(c); c.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; c.environment = e
	RenderingServer.global_shader_parameter_set("g_wind", 0.0)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(Game.opt("bake")); get_tree().quit()

