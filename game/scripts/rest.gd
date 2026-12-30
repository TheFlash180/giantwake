class_name Rest
extends Node3D
## How much of the journey is done, and what waits at the keeper's chair for whoever has done all of it.

var main: Node
var chair := Transform3D.IDENTITY
var lamp: ShaderMaterial
var light: OmniLight3D
var flies: GPUParticles3D
var sitting := false
var told := false
var clock := 0.0

func _init(m: Node) -> void: main = m; name = "Rest"

## five giants 30, the Round 5, sparks 35, waystones 15, runs with a medal 10, climbs with a medal 5
static func percent(main_: Node) -> int:
	var S: Dictionary = Game.S; var r: Runs = main_.runs; var n: float = S.awake.size() * 6.0 + (5.0 if S.ended else 0.0) + 35.0 * minf(1.0, S.sparks.size() / 80.0) + minf(S.stones.size(), 15)
	for i in Story.RUNS.size(): var t: float = S.times.get("run%d" % i, 0.0); n += 1.0 if t > 0.0 and r.medal(i, t) > 0 else 0.0
	for id in Game.ORDER: n += 1.0 if r.climb_medal(id) > 0 else 0.0
	return int(floorf(n + .001))
static func whole(main_: Node) -> bool: return percent(main_) >= 100
static func paint() -> int: return Story.PAINTS.size() - 1       # hers: the last in the list

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; chair = main.valley.chair; var o := chair.origin - chair.basis.x.normalized() * 1.5; o.y = Game.world.height(o.x, o.z)
	lamp = Props.glow(Color(1.0, .74, .42), .04); var n := Props.make("perch"); add_child(n); n.global_transform = Transform3D(chair.basis.orthonormalized(), o); n.add_child(Props.make("perch_lamp", lamp)); n.visibility_range_end = 400.0
	light = OmniLight3D.new(); light.light_color = Color(1.0, .74, .46); light.omni_range = 11.0; light.light_energy = 0.0; light.position = Vector3(.75, 2.5, 0); light.distance_fade_enabled = true; light.distance_fade_begin = 120; light.distance_fade_length = 40; n.add_child(light)
	flies = Fx.it._burst(46, 7.0, Fx.it.soft, Color(1.0, .82, .42, .9), Vector2(.05, .11), Vector2(.15, .6), 180.0, Vector3(0, .05, 0), .1, true); flies.one_shot = false; flies.explosiveness = 0.0; flies.randomness = 1.0; (flies.process_material as ParticleProcessMaterial).emission_sphere_radius = 7.0; flies.visibility_range_end = 200.0; add_child(flies); flies.global_position = chair.origin + Vector3.UP * 1.6; _light()

func _light() -> void: var on := whole(main); lamp.set_shader_parameter("power", 1.4 if on else .04); light.light_energy = 1.8 if on else 0.0; flies.emitting = on

func _physics_process(dt: float) -> void:
	clock += dt; var p: Player = Game.player
	if p == null or sitting or not main.playing() or main.busy(): return
	if clock > 2.0:
		clock = 0.0
		if not told and whole(main): told = true; _light(); if not paint() in Game.S.paints: main.hud.note("Nothing is left asleep", "A lamp is lit at the keeper's chair")
	if p.grounded and by_chair(p.global_position): main.prompt("use", "Sit a while"); if p.ctl.hit("use"): sit()

func by_chair(o: Vector3) -> bool: return told and o.distance_to(chair.origin) < 3.4 and o.distance_to(chair.origin) < o.distance_to(main.valley.stones[14].at)
func sit() -> void:
	main.runs.stop(false); sitting = true; var p: Player = Game.player; var hud: Hud = main.hud; main.skip_ok = true; p.to_legs(); p.frozen = true; p.vel = Vector3.ZERO; hud.cinema(true)
	var f := -chair.basis.z.normalized(); var side := chair.basis.x.normalized(); var s := chair.origin + side * 1.25; s.y = Game.world.height(s.x, s.z) + .6; p.put(s, f); var t0: float = main.clock; var c0 := chair.origin
	main.cam.held = func(c: Camera3D, _d: float): var k: float = main.clock - t0; var at := c0 - f * (5.2 + k * .16) + side * (1.9 - k * .05) + Vector3.UP * (1.9 + k * .07); at.y = maxf(at.y, Game.world.height(at.x, at.z) + .5); c.fov = 50.0; c.look_at_from_position(at, c0 + f * 9.0 + Vector3.UP * 1.0)
	Sound.tune("night", 3.0); await main.wait(2.2); hud.speak(Story.CHAIR[0], "", 4.4); await main.wait(4.2)
	for id: String in Game.ORDER:      # they answer, one after another
		if main.giants.has(id): var g: Giant = main.giants[id]; Sound.play("voice/" + id, p.global_position + (g.pos - p.global_position).limit_length(90.0), -3, 1.0, Level.VOICE_SIZE * 2); Fx.burst("shine", c0 + Vector3.UP * 2.6, Vector3.UP, 1.4)
		await main.wait(1.5)
	hud.speak(Story.CHAIR[1], "Odile", 6.0); await main.wait(6.6); main.skip_ok = false; hud.hush(); hud.cinema(false); main.cam.held = Callable(); main.cam.snap(); p.frozen = false; sitting = false; main.burr.mood = 1.0; main.retune()
	if not paint() in Game.S.paints: Game.S.paints.append(paint()); Game.S.paint = paint(); Game.dirty = true; main.apply_paint(); hud.note("New paint", Story.PAINTS[paint()][0]); Sound.play("medal"); Game.save_game()
