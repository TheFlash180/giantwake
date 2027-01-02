class_name Weather
extends Node
## Which sky is over Burr now. Every giant that is awake carries its own weather with it.

var w: World
var main: Node
var day := .32                    # 0..1, only turns once the Widow walks
var grow := 0.0
var wet := 0.0
var wind := .15
var snow := 0.0
var force := {}                   # a scene may hold the sky: {mood, t}
var force_k := 0.0
var shown := {}
var tick := 0.0
var flash := 0.0
var thunder_in := 9.0
var here := ""                    # whose weather Burr stands in
var fast := true
const RAINS := 250.0               # so long it rains round Marrow, then the sun comes through for so long
const CLEARS := 80.0
var rain_t := 0.0
var dry := 0.0
var wave_t := -1.0                 # seconds since a giant woke: its light runs out over the valley, and what it changes changes behind it
var wave_o := Vector2.ZERO
var greening := false
var bow_now := 0.0
const DUSK := {elev = 7.0, azim = 238.0, energy = .55, color = Color(.75, .72, .95), zenith = Color(.10, .13, .24), horizon = Color(.42, .38, .46), glow = Color(.55, .36, .42), lit = Color(.46, .44, .54), dark = Color(.17, .18, .26), cover = .5, fog = .0009, fogc = Color(.28, .29, .38), vol = .002, stars = .45, aurora = .12, amb = 2.0, exp = 1.55, sat = .95, bright = 1.0}

## the morning a new journey begins in: what stands in it is only a shape
## rain by night: dark, low clouds with a little of the moon behind them. (The rain of the day brought its daylight along, and put every lamp and window out)
const WET_NIGHT := {elev = 38.0, azim = 160.0, energy = .48, color = Color(.60, .74, 1.0), zenith = Color(.040, .055, .085), horizon = Color(.095, .130, .175), glow = Color(.09, .12, .18), lit = Color(.17, .215, .27), dark = Color(.05, .065, .09), cover = .88, fog = .0011, fogc = Color(.070, .098, .135), vol = .0026, stars = .8, aurora = .12, amb = 2.9, exp = 2.15, sat = .95, bright = 1.0}
const MIST := {elev = 13.0, azim = 60.0, energy = 1.25, color = Color(1.0, .80, .58), zenith = Color(.30, .40, .56), horizon = Color(.96, .76, .55), glow = Color(1.0, .60, .28), lit = Color(1.0, .82, .64), dark = Color(.56, .48, .50), cover = .60, fog = .0055, fogc = Color(.80, .62, .46), vol = .003, stars = 0.0, aurora = 0.0, amb = .9, exp = 1.15, sat = 1.02, bright = 1.0}
func mist(on: bool) -> void: take({"mood": MIST} if on else {}); force_k = 1.0 if on else 0.0; fast = true; tick = 0.0

func _init(world: World) -> void: w = world

## a scene gives the sky back, slowly
var letting: Tween
func let_go() -> void: letting = create_tween(); letting.tween_property(self, "force_k", 0.0, 8.0); letting.tween_callback(func(): force = {})
func take(m: Dictionary) -> void:
	if letting: letting.kill()
	force = m

func roll(at: Vector3, c: Color) -> void:
	wave_t = 0.0; wave_o = Vector2(at.x, at.z); greening = true; var k := lerpf(.3, 1.0, Game.set_.flashes)
	RenderingServer.global_shader_parameter_set("g_was", grow); RenderingServer.global_shader_parameter_set("g_wave_c", Vector3(c.r, c.g, c.b) * k)
func _roll(dt: float) -> void:
	if wave_t < 0.0: return
	wave_t += dt; var r := wave_t * 30.0 + wave_t * wave_t * 14.0
	if r > 4400.0: wave_t = -1.0
	RenderingServer.global_shader_parameter_set("g_wave", Vector4(wave_o.x, wave_o.y, r, lerpf(1.0, .4, minf(r / 900.0, 1.0)) if wave_t >= 0.0 else 0.0))

func _has(id: String) -> bool: return Game.is_awake(id)

func base() -> Dictionary:
	if Game.S.awake.is_empty(): return World.MOODS.still
	if _has("widow"):
		# a full day: fair, gold, night, morning
		var d := day; var F := World.MOODS.fair; var G := World.MOODS.gold; var N := World.MOODS.night
		if d < .5: return World.mix_mood(F, F, 0)
		if d < .62: return World.mix_mood(F, G, smoothstep(.5, .6, d))
		if d < .74: return World.mix_mood(G, N, smoothstep(.65, .73, d))
		if d < .92: return N
		return World.mix_mood(N, F, smoothstep(.92, .995, d))
	var k: float = .30 + .16 * Game.S.awake.size() + (.4 if _has("wether") else 0.0)
	var m := World.mix_mood(World.MOODS.still, World.MOODS.fair, clampf(k, 0, 1))
	return World.mix_mood(m, World.MOODS.gold, .35) if _has("wether") else m

func _process(dt: float) -> void:
	_roll(dt)
	if _has("widow"): day = fposmod(day + dt / 1100.0, 1.0)
	flash = maxf(0.0, flash - dt * 3.0)
	tick -= dt
	if tick > 0.0 and flash <= 0.0: return
	var step := .08 - tick; tick = .08
	var p: Node3D = Game.player
	if p == null: return
	var m := base(); var rainy := 0.0; var snowy := 0.0; here = ""; var o := p.global_position; var best := .25
	rain_t = fposmod(rain_t + step, RAINS + CLEARS) if _has("marrow") else 0.0; dry = smoothstep(RAINS, RAINS + 14.0, rain_t) * smoothstep(RAINS + CLEARS, RAINS + CLEARS - 14.0, rain_t); var bow := 0.0
	var windy := .15 + (.55 if _has("heron") else 0.0) + (.1 if _has("marrow") else 0.0)
	for id in main.giants:
		var g: Giant = main.giants[id]
		if not id in Game.ORDER: continue
		var k: float = smoothstep(560.0, 230.0, Vector2(g.pos.x - o.x, g.pos.z - o.z).length())
		if k <= .001: continue
		if k > best: best = k; here = id
		if Game.is_awake(id):
			match id:
				"marrow": bow = k * dry * (1.0 - force_k) * (1.0 - clampf(float(m.stars), 0.0, 1.0)); m = World.mix_mood(m, World.mix_mood(World.MOODS.rain, WET_NIGHT, clampf(float(m.stars), 0.0, 1.0)), k * .92 * (1.0 - .82 * dry)); rainy = k * (1.0 - .93 * dry)
				"heron": windy += k * .4
				"wether": m = World.mix_mood(m, World.MOODS.gold, k * .9)
				"widow": m = World.mix_mood(m, World.MOODS.night, k); snowy = k * .8
		elif id == "widow": m = World.mix_mood(m, DUSK, k); snowy = k * .25
		elif id == "wether": m = World.mix_mood(m, World.MOODS.gold, k * .3)
	if force.size(): m = World.mix_mood(m, force.mood, force_k); rainy = maxf(rainy * (1.0 - force_k), force.get("rain", 0.0) * force_k); snowy = maxf(snowy * (1.0 - force_k), force.get("snow", 0.0) * force_k)
	if o.y > 175.0 and _has("widow"): snowy = maxf(snowy, .4)
	# never jump: slide towards it
	var a := 1.0 - exp(-step * (1.6 if force.size() else .5)); if fast: a = 1.0
	if shown.is_empty(): shown = m.duplicate()
	shown = World.mix_mood(shown, m, a)
	var g2 := .0 + (.32 if _has("marrow") else 0.0) + (.68 if _has("thresher") else 0.0)
	grow = move_toward(grow, g2, step * .035) if not fast and not greening else g2; greening = false
	wet = move_toward(wet, clampf(rainy * .95 + (.12 if _has("marrow") else 0.0), 0, 1), step * .05) if not fast else rainy
	wind = move_toward(wind, windy, step * .08) if not fast else windy
	snow = move_toward(snow, 1.0 if _has("widow") else 0.0, step * .03) if not fast else (1.0 if _has("widow") else 0.0)
	var lake := 30.0 if _has("marrow") else 17.5
	w.set_lake(move_toward(w.lake_y, lake, step * .32) if not fast else lake)
	fast = false
	for kv in [["g_grow", grow], ["g_wet", wet], ["g_wind", wind], ["g_snow", snow]]: RenderingServer.global_shader_parameter_set(kv[0], kv[1])
	bow_now = lerpf(bow_now, bow, a); w.sky_mat.set_shader_parameter("bow", bow_now)
	var s := shown
	if flash > 0.0: s = shown.duplicate(); var fl: float = flash * Game.set_.flashes; s.exp += fl * 1.3; s.lit = Color(1, 1, 1).lerp(shown.lit, 1.0 - fl)
	w.set_mood(s); w.water_mat.set_shader_parameter("rain", rainy)
	Fx.it.rain_want = rainy; Fx.it.snow_want = snowy; Fx.it.motes_want = clampf(grow - rainy - snowy, 0, 1) * .9 + .12 * (1.0 - rainy)
	var high := clampf((o.y - 90.0) / 120.0, 0, 1)
	Sound.loop("rain", rainy * .8); Sound.loop("wind", (.16 + wind * .5) * (1.0 - high * .5)); Sound.loop("wind_high", maxf(high * (.35 + wind * .4), .6 * main.yard.lifts.draught if main.yard and main.yard.lifts else 0.0))
	var night := clampf(float(s.stars), 0, 1); Sound.loop("night", night * .5 * (1.0 - high)); Sound.loop("forest", grow * (1.0 - night) * (1.0 - rainy) * .5 * (1.0 - high) * (.35 + w.control(o.x, o.z).b))
	thunder_in -= step * rainy
	if thunder_in < 0.0:
		thunder_in = randf_range(14, 38); flash = 1.0; var d := randf_range(.6, 2.6); var at := o + Vector3(randf_range(-400, 400), 250, randf_range(-400, 400))
		get_tree().create_timer(d).timeout.connect(func(): Sound.play("thunder", at, -d * 3.0, 1.0, 260.0))
