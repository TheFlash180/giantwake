extends Node
## Every sound and all music. Missing files are simply silent.

const DIR := "res://assets/audio/"
var bank := {}
var flat: Array[AudioStreamPlayer] = []
var space: Array[AudioStreamPlayer3D] = []
var loops := {}
var music := {}             # name: [player, wanted volume 0..1, seconds to fade]
var now := ""
var layer_want := 0.0
var duck := 0.0             # a sting pushes the music down
var last := {}
var quiet := false
const MOVING := ["roll_mag", "roll_metal", "roll_dirt", "river", "glide", "tether_reel", "engine", "steam", "fire_heart", "brake"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	quiet = DisplayServer.get_name() == "headless" or Game.has("mute")
	for b in ["Music", "Effects", "Voices"]:
		if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b); AudioServer.set_bus_send(i, "Master")
	var rv := AudioEffectReverb.new(); rv.room_size = .72; rv.damping = .55; rv.wet = .10; rv.dry = 1.0; rv.hipass = .25; AudioServer.add_bus_effect(AudioServer.get_bus_index("Effects"), rv)
	var rv2 := AudioEffectReverb.new(); rv2.room_size = .95; rv2.damping = .3; rv2.wet = .22; rv2.dry = 1.0; AudioServer.add_bus_effect(AudioServer.get_bus_index("Voices"), rv2)
	var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 20000; AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), lp)
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -.5; AudioServer.add_bus_effect(0, lim)
	for i in 14: var p := AudioStreamPlayer.new(); p.bus = "Effects"; add_child(p); flat.append(p)
	for i in 18: var p := AudioStreamPlayer3D.new(); p.bus = "Effects"; p.max_distance = 1200; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(p); space.append(p)
	volumes(); if not quiet: _ask()

## every sound is read from the disk by the other threads while the valley is made, so that none has to be when it is first heard
var asked := []
var held := []
func _ask() -> void:
	for d in ["sfx/", "voice/", "loop/", "music/"]:
		for f in ResourceLoader.list_directory(DIR + d): if f.ends_with(".ogg") and ResourceLoader.load_threaded_request(DIR + d + f) == OK: asked.append(DIR + d + f)
func _keep() -> void:
	for i in mini(asked.size(), 4):
		var f: String = asked.pop_front(); var st := ResourceLoader.load_threaded_get_status(f)
		if st == ResourceLoader.THREAD_LOAD_LOADED: held.append(ResourceLoader.load_threaded_get(f))
		elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS: asked.append(f)

func volumes() -> void:
	for k in [["Master", "master"], ["Music", "music"], ["Effects", "effects"], ["Voices", "voices"]]:
		var i := AudioServer.get_bus_index(k[0]); var v: float = Game.set_[k[1]]; AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, .0001))); AudioServer.set_bus_mute(i, v < .01)

func muffle(on: bool) -> void:
	var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(AudioServer.get_bus_index("Music"), 0)
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(lp, "cutoff_hz", 900.0 if on else 20000.0, .4)

func _get_bank(n: String) -> Array:
	if not bank.has(n):
		var l := []
		for i in range(1, 9):
			var f := "%s%s_%d.ogg" % [DIR, n if "/" in n else "sfx/" + n, i]
			if ResourceLoader.exists(f): l.append(load(f))
			else: break
		bank[n] = l
	return bank[n]

## which take: never one of the last two (of three, never the last), so no knock is heard twice in a row
func _pick(n: String, k: int) -> int:
	var h: Array = last.get_or_add(n, []); var free := range(k).filter(func(i: int) -> bool: return not i in h); var i: int = free.pick_random() if free.size() else 0
	h.append(i); while h.size() > mini(2, k - 2 if k > 2 else k - 1): h.pop_front()
	return i

func play(n: String, at := Vector3.INF, vol := 0.0, pitch := 1.0, size := 6.0) -> void:
	if quiet: return
	var l := _get_bank(n)
	if l.is_empty(): return
	var i := _pick(n, l.size()); var pt := pitch * randf_range(.95, 1.05); vol += randf_range(-1.2, 1.0)
	if at == Vector3.INF:
		for p in flat: if not p.playing: p.bus = "Effects"; p.stream = l[i]; p.volume_db = vol; p.pitch_scale = pt; p.play(); return
	else:
		for p in space: if not p.playing: p.bus = "Voices" if n.begins_with("voice/") else "Effects"; p.stream = l[i]; p.unit_size = size; p.volume_db = vol; p.pitch_scale = pt; p.global_position = at; p.play(); return

## one clean step of a five-note scale, for things gathered in a row
const SCALE := [1.0, 1.125, 1.25, 1.5, 1.6667, 2.0, 2.25, 2.5, 3.0]
func step(n: String, k: int, vol := 0.0) -> void:
	if quiet: return
	var l := _get_bank(n)
	if l.is_empty(): return
	for p in flat: if not p.playing: p.bus = "Effects"; p.stream = l[0]; p.volume_db = vol; p.pitch_scale = SCALE[clampi(k, 0, SCALE.size() - 1)] * .75; p.play(); return

## a steady sound: call every frame with how loud (0..1) and how fast
func loop(n: String, vol: float, pitch := 1.0, at: Node3D = null) -> void:
	if quiet: return
	if not loops.has(n):
		if vol < .01: return
		var f := DIR + "loop/" + n + ".ogg"
		if not ResourceLoader.exists(f): loops[n] = null; return
		var s: AudioStreamOggVorbis = load(f); s.loop = true
		var p: Node = AudioStreamPlayer.new() if at == null else AudioStreamPlayer3D.new()
		p.stream = s; p.bus = "Effects"; p.volume_db = -80
		if at: p.unit_size = 14.0; p.max_distance = 500; at.add_child(p)
		else: add_child(p)
		loops[n] = p; p.play(randf() * s.get_length())
	var p2: Variant = loops[n]
	if p2 == null or not is_instance_valid(p2): loops.erase(n) if p2 != null else null; return
	var g: float = lerpf(db_to_linear(p2.volume_db), vol, .12); p2.volume_db = linear_to_db(maxf(g, .00005)); p2.pitch_scale = clampf(pitch, .2, 3.0)
	if p2.stream_paused and g > .002: p2.stream_paused = false
	elif not p2.stream_paused and g < .0008: p2.stream_paused = true

## at once, before the valley is taken down
func cut() -> void:
	for p in loops.values(): if is_instance_valid(p): p.volume_db = -80; p.stream_paused = true

# --- music ------------------------------------------------------------------------
func _track(n: String, looped: bool) -> Array:
	if not music.has(n):
		var f := DIR + "music/" + n + ".ogg"
		if not ResourceLoader.exists(f): return []
		var s: AudioStreamOggVorbis = load(f); s.loop = looped
		var p := AudioStreamPlayer.new(); p.stream = s; p.bus = "Music"; p.volume_db = -80; add_child(p); music[n] = [p, 0.0, 2.0]
	return music[n]

## cross-fade to a piece; a giant's piece has a second layer that `drive` brings in
func tune(n: String, fade := 4.0) -> void:
	if quiet or n == now: return
	now = n
	for k in music: music[k][1] = 0.0; music[k][2] = fade
	if n == "": return
	var pair := [n + "_a", n + "_b"] if ResourceLoader.exists(DIR + "music/" + n + "_a.ogg") else [n]
	for k in pair:
		var t := _track(k, not k.begins_with("wake") and k != "end")
		if t.is_empty(): continue
		t[1] = 1.0; t[2] = fade; t[0].stream_paused = false
	for k in pair: if music.has(k) and not music[k][0].playing: music[k][0].play()
	if pair.size() == 2 and music.has(pair[1]): music[pair[1]][0].seek(music[pair[0]][0].get_playback_position())

func drive(v: float) -> void: layer_want = clampf(v, 0, 1)

func _process(dt: float) -> void:
	if asked.size(): _keep()
	duck = maxf(0.0, duck - dt)
	if get_tree().paused: for n in MOVING: if is_instance_valid(loops.get(n)): loop(n, 0.0, loops[n].pitch_scale)   # nobody else quietens these while the world stands still
	_layer = move_toward(_layer, layer_want, dt * .4)
	for k in music:
		var t: Array = music[k]; var want: float = t[1] * (_layer if k.ends_with("_b") else 1.0) * (.35 if duck > 0.0 else 1.0)
		var v := db_to_linear(t[0].volume_db); v = move_toward(v, want, dt / maxf(t[2], .1)); t[0].volume_db = linear_to_db(maxf(v, .00005))
		if v < .0001 and t[1] == 0.0 and t[0].playing: t[0].stop()
var _layer := 0.0
