class_name Works
extends "res://scripts/main.gd"
## The second world. So far six rooms in plain colours, to find out whether its one idea is fun: Burr is the missing cog.
## Reached from the first screen: Options, Play, "Second world: a first try" (or with --place=works).

var crew: Array = []            # every Burr that is here
var crates: Array[Crate] = []
var hubs: Array[Hub] = []
var lamps := []                 # [place, its light]
var bells := []                 # [place, what it puts back]
var slabs: Array[Slab] = []
var gates := {}                 # name -> Slab
var solved := {}
var mats_ := {}

func _ready() -> void:
	Game.main = self; Game.player = null; Engine.time_scale = 1.0; get_tree().paused = false
	var boot := Boot.new(); add_child(boot); await get_tree().process_frame
	var w := WorksWorld.new(); w.name = "World"; add_child(w); w.progress.connect(boot.to); await w.build()
	fx = Fx.new(); add_child(fx); weather = Weather.new(w); weather.main = self; runs = Runs.new(self); finale = Finale.new(self); rest = null      # these three belong to the valley: here they only say "not now"
	ctl = Controls.new(); add_child(ctl); pl = Player.new(); pl.ctl = ctl; add_child(pl); crew.append(pl); cam = CamRig.new(pl, ctl); add_child(cam); feel = Feel.new(pl, ctl); add_child(feel); burr = Burr.new(pl); pl.add_child(burr); add_child(BurrSound.new(self))
	hud = Hud.new(self); add_child(hud); menu = Menu.new(self); add_child(menu); way = Way.new(self); add_child(way)
	_first(w)
	gfx = Gfx.new(); gfx.main = self; add_child(gfx); gauge = Gauge.new(self); guide = Guide.new(self); apply_play(); _gifts(); apply_paint(); boot.to(.95); await get_tree().process_frame
	pl.put(Vector3(0, 1, 2), Vector3.FORWARD); pl.set_perch(pl.global_transform, null)
	if not Game.testing and not Game.has("film"): restore(_kept())
	pl.hearts.changed.connect(func(by: int): _heart(by)); pl.hearts.out.connect(_spent); pl.recalled.connect(func(): pl.hearts.fill()); pl.kicked.connect(func(): for c in crates + points: if c.kicked(pl): break)
	phase = "play"
	if Game.has("test"): boot.queue_free(); add_child(load("res://tests/%s.gd" % Game.opt("test")).new()); return
	if Game.has("film"): boot.queue_free(); hud.black.visible = false; add_child(load("res://tests/film.gd").new()); return
	boot.go(); hud.black.modulate.a = 1.0; hud.fade(0.0, 1.0)

func _exit_tree() -> void: for n: Node in [weather, runs, finale, gauge, guide]: if n and not n.is_inside_tree(): n.queue_free()
## whoever gets this far has woken all five
func _gifts() -> void: apply_gifts(); pl.can_tether = true; pl.strong = true; pl.can_glide = true
func apply_gifts() -> void: super(); if pl: pl.can_tether = true; pl.strong = true; pl.can_glide = true
func busy() -> bool: return going

# --- what is remembered: one small list, which is also all a friend's game would have to be told
const KEPT := "user://works.json"      # of no journey in particular, as long as these are only rooms to try things in
const ROOMS_V := 1                     # another number whenever a room changes, and what was kept is left alone. New rooms at the end need none: their things come last in every list
var at_lamp := -1
func state() -> Dictionary: return {v = ROOMS_V, lamp = at_lamp, solved = solved.keys(), hubs = hubs.map(func(h: Hub): return h.k), slabs = slabs.map(func(s: Slab): return [s.k, s.goal]), crates = crates.map(func(c: Crate): return [c.now.origin.x, c.now.origin.y, c.now.origin.z])}
func restore(s: Dictionary) -> void:
	if int(s.get("v", 0)) != ROOMS_V or not (s.get("hubs") is Array and s.get("slabs") is Array and s.get("crates") is Array and s.get("solved") is Array): return
	if s.hubs.size() > hubs.size() or s.slabs.size() > slabs.size() or s.crates.size() > crates.size(): return
	solved.clear(); for k: String in s.solved: if gates.has(k): solved[k] = true
	for i in s.hubs.size(): hubs[i].k = clampf(s.hubs[i], 0.0, 1.0); hubs[i].turned.emit(hubs[i].k)
	for i in s.slabs.size(): var q := slabs[i]; q.k = clampf(s.slabs[i][0], 0.0, 1.0); q.goal = s.slabs[i][1]; q.fresh = true; q.move_to(q.from * (q.way.call(q.k) as Transform3D))
	for w: Pool in (Game.world as WorksWorld).pools: w.y = w.goal; w._show()
	for i in s.crates.size(): var c := crates[i]; c.v = Vector3.ZERO; c.fresh = true; c.move_to(Transform3D(c.home.basis, Vector3(s.crates[i][0], s.crates[i][1], s.crates[i][2])))
	at_lamp = clampi(int(s.get("lamp", -1)), -1, lamps.size() - 1)
	if at_lamp >= 0:
		var t: Transform3D = lamps[at_lamp][0]; pl.perch_key = str(t.origin); pl.set_perch(t, null); pl.put(t.origin + Vector3.UP, Vector3.FORWARD)
		for q in lamps: q[1].set_shader_parameter("power", 1.3 if q == lamps[at_lamp] else .1)
func _kept() -> Dictionary:
	if not FileAccess.file_exists(KEPT): return {}
	var j := JSON.new(); return j.data if j.parse(FileAccess.get_file_as_string(KEPT)) == OK and j.data is Dictionary else {}
func keep() -> void:
	if Game.testing or phase != "play" or Game.has("film"): return
	var f := FileAccess.open(KEPT + ".new", FileAccess.WRITE); if f == null: return
	var ok := f.store_string(JSON.stringify(state())); f.close(); if ok: DirAccess.rename_absolute(KEPT + ".new", KEPT)
func afresh() -> void:
	if phase == "leave": return
	phase = "leave"; menu.close(); get_tree().paused = false; await hud.fade(1.0, .5).finished; Sound.cut(); if FileAccess.file_exists(KEPT): DirAccess.remove_absolute(KEPT)
	get_tree().reload_current_scene()
func quit() -> void: keep(); super()

## back to the valley, as it was left
func restart() -> void:
	if phase == "leave": return
	keep(); phase = "leave"; menu.close(); get_tree().paused = false; await hud.fade(1.0, .5).finished; Sound.cut(); Game.S = Game.FRESH.duplicate(true); Game.load_game(); Game.dirty = false; Game.place = "valley"; get_tree().change_scene_to_file("res://scenes/main.tscn")
func can_skip() -> bool: return false
func travel_spots() -> Array: return []
func goal_text() -> String: return ROOMS[room][1] if told else "Find what wants turning"
func goals() -> Array: return []

## whoever is stuck: after two minutes in a room Burr looks at what matters, after four the hint says it. Where the room ends, and what is said
const ROOMS := [[-58.0, "The second hub lifts the door, but it sinks again. Be quick."],
	[-104.0, "A crate floats. Lead it over the plate with the tether, then let the water out."],
	[-149.4, "Let the water carry the crate to the lift. The blue wall is for a wheel."],
	[-181.0, "A door can't close on something that stands under it."],
	[-204.5, "Burr weighs more than one crate, but less than two."],
	[-1e9, "A kick at the orange post moves a piece of the road."]]
var keys: Array[Callable] = []   # for each room: what matters in it now
var room := 0
var stuck := 0.0
var told := false
var eyes := 0.0                  # until Burr looks away again
func _top() -> bool: return room == ROOMS.size() - 1 and pl.global_position.y > 48.0      # nothing comes after this yet
func _help(dt: float) -> void:
	var z := pl.global_position.z; var was := room
	while room < ROOMS.size() - 1 and z < ROOMS[room][0] - 1.0: room += 1
	if room != was or _top(): stuck = 0.0; told = false
	if eyes > 0.0: eyes -= dt; if eyes <= 0.0: burr.look_at_p = Vector3.INF
	if _top() or not Game.set_.hints or pl.frozen: return
	var t := stuck; stuck += dt
	if stuck > 120.0 and eyes <= 0.0 and floorf(stuck / 12.0) != floorf(t / 12.0):
		var at: Vector3 = keys[room].call(); burr.look_at_p = at; eyes = 3.5; Fx.burst("shine", at, Vector3.UP, 1.4 * clampf(at.distance_to(pl.global_position) / 5.0, 1.0, 5.0)); Sound.play("perch", at, 0, 1.4, 30)      # as large from afar as from close by
	if stuck > 240.0 and not told: told = true; hud.speak(ROOMS[room][1], "", 9.0)

func _process(dt: float) -> void:
	clock += dt
	if phase != "play": return
	_help(dt)
	if not Game.testing and ctl.hit("pause"): menu.open("pause")

func _physics_process(_dt: float) -> void:
	for p: Player in crew:
		var o := p.global_position
		for l in lamps: if o.distance_squared_to(l[0].origin) < 5.0 and p.grounded and not p.frozen:
			p.hearts.fill()
			if p.perch_key != str(l[0].origin):
				p.perch_key = str(l[0].origin); p.set_perch(l[0], null); Sound.play("perch"); at_lamp = lamps.find(l); keep()
				for q in lamps: q[1].set_shader_parameter("power", 1.3 if q == l else .1)
		for b in bells: if o.distance_squared_to(b[0]) < 6.0:
			prompt("use", "Put everything back")
			if p.ctl.hit("use"): Sound.play("gong", b[0], -4, 1.6, 20); (b[1] as Callable).call(); return

# --- building ---------------------------------------------------------------------------
func mat(c: Color) -> StandardMaterial3D:
	if mats_.has(c): return mats_[c]
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = .9; m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE * .25
	var im := Image.create(64, 64, true, Image.FORMAT_RGB8); for y in 64: for x in 64: im.set_pixel(x, y, Color(.80, .80, .80) if x < 2 or y < 2 else Color(.97, .97, .97) if (x < 32) == (y < 32) else Color.WHITE)
	im.generate_mipmaps(); m.albedo_texture = ImageTexture.create_from_image(im); mats_[c] = m; return m
const WALL := Color(.62, .60, .56)
const FLOOR := Color(.50, .50, .48)
const MOVES := Color(.74, .46, .20)      # whatever a hub moves
const LOOSE := Color(.80, .66, .30)      # whatever Burr can push
const MAGNET := Color(.55, .80, .95)

## a block from one corner to the other
func block(a: Vector3, b: Vector3, c := WALL) -> void:
	var s := StaticBody3D.new(); s.collision_layer = 3; s.collision_mask = 0; s.position = (a + b) * .5; var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = (b - a).abs(); m.mesh = bm; m.material_override = mat(c); s.add_child(m)
	var q := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = bm.size; q.shape = sh; s.add_child(q); add_child(s)
func hub(at: Vector3, look: Vector3, rate := .3, slip := 0.0) -> Hub: var h := Hub.new(Transform3D(Basis.looking_at(look, Vector3.UP), at), mat(MOVES), rate, slip); h.by = crew; add_child(h); hubs.append(h); return h
func crate(at: Vector3, size := 1.5) -> Crate: var c := Crate.new(Transform3D(Basis.IDENTITY, at), mat(LOOSE), size); c.by = crew; add_child(c); crates.append(c); return c
func plate(at: Vector3, s := 2.4) -> Plate: var p := Plate.new(at, s); p.things = crates; p.by = crew; add_child(p); return p
func slab(at: Transform3D, size: Vector3, off: Vector3, w: Callable, speed := 1.0) -> Slab: var s := Slab.new(at, size, off, mat(MOVES), w); s.speed = speed; add_child(s); slabs.append(s); return s
func pool(a: Vector3, b: Vector3, y: float) -> Pool: var p := Pool.new(AABB(a, b - a), y); add_child(p); (Game.world as WorksWorld).pools.append(p); return p
func lamp(at: Vector3) -> void:
	var g := Props.glow(Color(1.0, .7, .3), .1); var n := Props.make("perch", g); n.position = at; add_child(n); lamps.append([Transform3D(Basis.IDENTITY, at), g])
func bell(at: Vector3, f: Callable) -> void:
	var g := Props.glow(Color(.5, 1.0, .7), .6); var m := MeshInstance3D.new(); var s := CylinderMesh.new(); s.top_radius = .12; s.bottom_radius = .16; s.height = 1.5; m.mesh = s; m.material_override = mat(WALL); m.position = at + Vector3.UP * .75; add_child(m)
	var b := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = .3; q.height = .6; b.mesh = q; b.material_override = g; b.position = at + Vector3.UP * 1.7; add_child(b); bells.append([at, f])
## a door in the wall between two rooms, x from -2.5 to 2.5
func door(key: String, y: float, z: float, seen := false) -> Slab:
	for q: Vector2 in [Vector2(-8, -2.5), Vector2(2.5, 8)]:      # with a slot to look through, too low to get through
		if not seen: block(Vector3(q.x, y, z - .5), Vector3(q.y, y + 13, z + .5)); continue
		block(Vector3(q.x, y, z - .5), Vector3(q.y, y + 1.2, z + .5)); block(Vector3(q.x, y + 1.9, z - .5), Vector3(q.y, y + 13, z + .5)); block(Vector3(q.x, y + 1.2, z - .5), Vector3(q.x + 1.0, y + 1.9, z + .5)); block(Vector3(q.y - 1.0, y + 1.2, z - .5), Vector3(q.y, y + 1.9, z + .5))
	block(Vector3(-2.5, y + 4.4, z - .5), Vector3(2.5, y + 13, z + .5))
	var s := slab(Transform3D(Basis.IDENTITY, Vector3(0, y + 2.2, z)), Vector3(4.9, 4.3, .5), Vector3.ZERO, func(k: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3.UP * 4.3 * k), .8); gates[key] = s; return s
func solve(key: String) -> void:
	if solved.has(key): return
	solved[key] = true; gates[key].goal = 1.0; Sound.play("clamp_break", gates[key].global_position, 2); Fx.burst("shine", gates[key].global_position, Vector3.UP, 2.0); pl.ctl.rumble(.5, .6, .3); burr.mood = 1.0; keep()

## a door held open by a plate: it falls shut when Burr steps off, and stays open once something lies there
func held_by(on: bool, stays: bool, key: String) -> void:
	if stays: solve(key)
	elif not solved.has(key): gates[key].goal = 1.0 if on else 0.0; gates[key].speed = .5 if on else 14.0      # too quick for a dash from the plate

func _first(_w: World) -> void:
	# --- one: a hub raises a ramp, and a second holds a gate for as long as it takes to roll there
	block(Vector3(-8, -1, -45), Vector3(8, 0, 6), FLOOR); block(Vector3(-9, -1, -150), Vector3(-8, 32, 6)); block(Vector3(8, -1, -150), Vector3(9, 32, 6)); block(Vector3(-9, -1, 6), Vector3(9, 16, 7)); lamp(Vector3(-3, 0, 1))
	block(Vector3(-8, 0, -58), Vector3(8, 9, -32.2), FLOOR)
	var a := hub(Vector3(5, 0, -8), Vector3.FORWARD, .35); var top := asin(8.8 / 20.0)
	var ramp := slab(Transform3D(Basis.IDENTITY, Vector3(0, .2, -12)), Vector3(4, .4, 20), Vector3(0, 0, -10), func(k: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, top * k), Vector3(0, 0, -20.0 * (1.0 - cos(top * k)))), 9.0)
	a.turned.connect(func(k: float): ramp.goal = k)
	lamp(Vector3(-4, 9, -35)); var b := hub(Vector3(5, 9, -40), Vector3.FORWARD, .9, .2); var g := door("one", 9, -58); g.speed = 9.0; b.turned.connect(func(k: float): g.goal = maxf(k, 1.0 if solved.has("one") else 0.0))
	# --- two: a crate must lie on a plate that only water can carry it to
	block(Vector3(-8, -1, -65.7), Vector3(8, 9, -58), FLOOR); block(Vector3(-8, -1, -66), Vector3(-2.5, 9, -65.7), FLOOR); block(Vector3(2.5, -1, -66), Vector3(8, 9, -65.7), FLOOR); block(Vector3(-8, -1, -96), Vector3(-2.5, 9, -66), FLOOR); block(Vector3(2.5, -1, -96), Vector3(8, 9, -66), FLOOR); block(Vector3(-2.5, -1, -96), Vector3(2.5, 0, -66), FLOOR); block(Vector3(-8, -1, -109.7), Vector3(8, 9, -96), FLOOR); block(Vector3(-8, -1, -110), Vector3(-2.5, 9, -109.7), FLOOR); block(Vector3(2.5, -1, -110), Vector3(8, 9, -109.7), FLOOR)
	block(Vector3(-2.5, 0, -96), Vector3(2.5, 4, -87), FLOOR); lamp(Vector3(-3, 9, -60)); var c := crate(Vector3(0, 9.76, -63)); var w2 := pool(Vector3(-2.5, 0, -96), Vector3(2.5, 9, -66), .3)
	var h2 := hub(Vector3(-6, 9, -63), Vector3.FORWARD, .35); h2.turned.connect(func(k: float): w2.goal = lerpf(.3, 7.6, k)); var p2 := plate(Vector3(0, 4.06, -91)); door("two", 9, -104); p2.pressed.connect(held_by.bind("two"))
	road([[Vector3(-2.5, 0, -66.004), Vector3(2.5, 9.004, -65.7)], [Vector3(-2.5, 8.8, -66.004), Vector3(2.5, 9.004, -64.2)]])      # whoever falls in dry rolls out again
	bell(Vector3(6.5, 9, -60), func(): c.put_back(); h2.put_back())
	# --- three: water, a lift, and a wall only a wheel can climb
	lamp(Vector3(-3, 9, -106)); block(Vector3(-8, -1, -132), Vector3(-2.5, 9, -110), FLOOR); block(Vector3(2.5, -1, -132), Vector3(8, 9, -110), FLOOR); block(Vector3(-2.5, -1, -132), Vector3(2.5, 0, -110), FLOOR); block(Vector3(-8, -1, -150), Vector3(8, 18, -132), FLOOR)
	road([[Vector3(-2.5, 0, -110.004), Vector3(2.5, 9.004, -109.7)], [Vector3(-2.5, 8.8, -110.004), Vector3(2.5, 9.004, -108.2)]])
	var d := crate(Vector3(0, .76, -113)); var w3 := pool(Vector3(-2.5, 0, -132), Vector3(2.5, 9, -110), .3); var h3 := hub(Vector3(-6, 9, -108), Vector3.FORWARD, .35); h3.turned.connect(func(k: float): w3.goal = lerpf(.3, 7.6, k))
	var lift := slab(Transform3D(Basis.IDENTITY, Vector3(0, .05, -128.95)), Vector3(4.9, .3, 6.0), Vector3.ZERO, func(k: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3.UP * 17.81 * k), 9.0); var h4 := hub(Vector3(6, 9, -108), Vector3.FORWARD, .16); h4.turned.connect(func(k: float): lift.goal = k)
	road([[Vector3(-7, 9, -132), Vector3(-4, 18.06, -131.7)], [Vector3(-7, 17.8, -136), Vector3(-4, 18.06, -131.7)]])
	var p3 := plate(Vector3(0, 18.06, -141), 4.0); door("three", 18, -149.4); p3.pressed.connect(held_by.bind("three")); bell(Vector3(6.5, 9, -106), func(): d.put_back(); h3.put_back(); h4.put_back())
	_harder(); _keys(ramp)

## what matters in each room, for whoever is stuck
func _keys(ramp: Slab) -> void:
	keys = [func(): return hubs[1 if ramp.k > .8 else 0].t.origin + Vector3.UP * 2.1, func(): return crates[0].now.origin, func(): return crates[1].now.origin, func(): return crates[2].now.origin, func(): return (gates["five"] as Slab).now.origin, func(): return points[0].global_position + Vector3.UP * 2.0]

## the owner found the first three too easy (2 January 2027): each of these is one thought to have, not more things to do
func _harder() -> void:
	block(Vector3(-9, 9, -236), Vector3(-8, 44, -150)); block(Vector3(8, 9, -236), Vector3(9, 44, -150)); block(Vector3(-8, 9, -197.2), Vector3(8, 18, -150), FLOOR)
	# --- four: one hub, two gates, and never both open. The first can be jammed with the crate
	lamp(Vector3(-3, 18, -153)); var e := crate(Vector3(-4, 19.01, -161), 2.0); var h := hub(Vector3(5, 18, -158), Vector3.FORWARD, .45)
	var a := door("four", 18, -170, true); var b := door("four_b", 18, -181); a.speed = 1.6; b.speed = 1.6; b.k = 1.0; b.goal = 1.0
	h.turned.connect(func(k: float):
		var t := e.now.origin; var under := absf(t.z + 170.0) < 1.2 and absf(t.x) < 2.4 and t.y < 20.0; var least := (e.size + .06) / 4.3 if under else 0.0
		a.goal = maxf(clampf((k - .55) / .45, 0.0, 1.0), least); b.goal = clampf((.45 - k) / .45, 0.0, 1.0))
	bell(Vector3(6.5, 18, -153), func(): e.put_back(); h.put_back())
	# --- five: two floors on one rope. Burr outweighs one crate, not two, and has to stand there first
	lamp(Vector3(-3, 18, -185)); block(Vector3(-8, 9, -204.5), Vector3(-4.5, 18, -197.2), FLOOR); block(Vector3(-.5, 9, -204.5), Vector3(8, 18, -197.2), FLOOR); block(Vector3(-4.5, 9, -204.5), Vector3(-.5, 9.6, -197.2), FLOOR); block(Vector3(-8, 9, -236), Vector3(8, 26, -204.5), FLOOR)
	road([[Vector3(-4.5, 9.6, -197.504), Vector3(-.5, 18.004, -197.2)], [Vector3(-4.5, 17.8, -197.504), Vector3(-.5, 18.004, -195.7)]])
	var c1 := crate(Vector3(-6.3, 18.76, -189)); var c2 := crate(Vector3(4, 18.76, -192))
	var sc := Balance.new(Vector3(-2.5, 17.9, -201.0), Vector3(3.3, 18.05, -201.0), Vector3(3.9, .3, 6.9), 8.0, mat(MOVES)); sc.things = [c1, c2]; sc.by = crew; add_child(sc); gates["five"] = sc.right; slabs.append(sc.left); slabs.append(sc.right)
	bell(Vector3(6.5, 18, -185), func(): c1.put_back(); c2.put_back())
	lamp(Vector3(0, 26, -216)); _ride()

# --- six: a ride, and a thought on the way. The road leads round and round until a kick throws the points
const RING := Vector3(0, 26, -263.05)
const SPLIT := [deg_to_rad(248.0), deg_to_rad(274.0)]
var points: Array[Points] = []
var ring: Track                  # for the robot
var bridge: Track
var climb: Track
func _ride() -> void:
	var at := func(t: float) -> Vector3: return RING + Vector3(sin(t) * 24.0, 3.5 * (1.0 - cos(t)), cos(t) * 24.0)
	var lean := func(t: float) -> float: return .55 * pow(sin(t * .5), 2.0)
	ring = Track.new(Track.along(at, lean, SPLIT[1], SPLIT[0] + TAU)); add_child(ring)
	var piece := Track.along(at, lean, SPLIT[0], SPLIT[1]); var h := piece[0]; var up := deg_to_rad(25.0)
	bridge = Track.new(piece, Color(1.0, .30, .06), func(k: float) -> Transform3D: return h * Transform3D(Basis(Vector3.RIGHT, up * smoothstep(0.0, 1.0, k)), Vector3.ZERO) * h.affine_inverse()); bridge.speed = .9; add_child(bridge); slabs.append(bridge)
	var e: Transform3D = (bridge.way.call(1.0) as Transform3D) * piece[-1]; var y0 := e.origin.y; var y1 := RING.y + 24.01; var turn := deg_to_rad(266.0)
	var slope := -e.basis.z.y / Vector2(e.basis.z.x, e.basis.z.z).length() * 24.0 * turn
	var line := func(k: float) -> Vector3:
		var t: float = SPLIT[1] + turn * k; var r := lerpf(24.0, 11.1, smoothstep(.1, 1.0, k)); var k2 := k * k; var k3 := k2 * k
		return Vector3(RING.x + sin(t) * r, (2 * k3 - 3 * k2 + 1) * y0 + (k3 - 2 * k2 + k) * slope + (3 * k2 - 2 * k3) * y1, RING.z + cos(t) * r)
	var off: Vector3 = e.origin - line.call(0.0); var path := func(k: float) -> Vector3: return (line.call(k) as Vector3) + off * (1.0 - smoothstep(0.0, .25, k))
	var way_up := Track.along(path, func(k: float) -> float: return lerpf(lean.call(SPLIT[1]), .5, smoothstep(0.0, .2, k)) * (1.0 - smoothstep(.75, 1.0, k)), 0.0, 1.0)
	for i in 4: way_up.append(Transform3D(Basis.looking_at(Vector3.LEFT, Vector3.UP), Vector3(-1.25 * (i + 1), y1, way_up[-1].origin.z)))      # on over the platform: where a road just ends, the wheel rolls round its edge
	climb = Track.new(way_up); add_child(climb)
	var s := 2.65; var f := Track.along(at, lean, s, s + .1)[0]; var post := Points.new(f * Transform3D(Basis.IDENTITY, Vector3(-3.5, 0, 0)), mat(MOVES), bridge); add_child(post); points.append(post)
	block(Vector3(-36, 49, -281), Vector3(0, 50, -252), FLOOR); block(Vector3(-37, 49, -281), Vector3(-36, 53, -252)); block(Vector3(-5, 0, -268), Vector3(5, 49, -258)); lamp(Vector3(-14, 50, -268))

## a magnet road made of blocks
func road(parts: Array) -> void:
	var m := MovingPart.new(); m.collision_layer = 1 | 2 | 4; m.move_to(Transform3D.IDENTITY); add_child(m)
	for q in parts:
		var s := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = (q[1] - q[0]).abs(); s.mesh = b; s.material_override = mat(MAGNET); s.position = (q[0] + q[1]) * .5; m.add_child(s); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = b.size; c.shape = x; c.position = s.position; m.add_child(c)
