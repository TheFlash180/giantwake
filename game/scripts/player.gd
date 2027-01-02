class_name Player
extends CharacterBody3D
## Burr. Two legs or a wheel. All speeds are measured against whatever Burr stands on (`ride`),
## so a walking giant feels as steady as the ground.

signal landed(speed: float)
signal kicked
signal hopped(air: bool)
signal recalled
signal shifted(wheel: bool)

const R := .55                 # the wheel
const RUN := 9.5
const SPRINT := 13.5
const RUN_ACC := 62.0
const JUMP := 10.6
const HOP := 9.6
const GRAV := 25.0
const FALL_MAX := 42.0
const WHEEL_TOP := 27.0
const WHEEL_ACC := 17.0
const MAG_TOP := 18.0           # on the giants' roads: slower than on the ground, there is little room up there
const GLIDE := 19.5             # how fast the sail carries, and how fast it sinks
const SINK := 4.4
const BRAKE := 38.0             # from full speed to nothing in under a second
const KICK := 13.0
const L_SOLID := 1
const L_MAG := 4
const L_TREE := 32              # trunks stop Burr but not the camera, which thins them out instead
const L_RAIL := 16             # railings: low walls that only Burr feels

var ctl: Controls
var cam: CamRig
var up := Vector3.UP
var wheel := false
var mag := false
var grounded := false
var ride: MovingPart = null
var vel := Vector3.ZERO        # against `ride`
var face := Vector3.FORWARD    # where Burr looks
var coyote := 0.0
var buffer := 0.0
var hops := 1
var charge := 1.0              # what a kick costs
var charge_max := 1.0
var kick_t := 0.0
signal gliding_changed(on: bool)
var gliding := false:
	set(v): if v != gliding: gliding = v; gliding_changed.emit(v)
var can_glide := false
var can_tether := false
var rope: Node3D = null
var rope_len := 0.0
var aim: Node3D = null         # the anchor a tether would take now
var perch := Transform3D.IDENTITY  # where a fall brings you back, in the space of perch_on
var perch_on: MovingPart = null
var frozen := false
var hearts := Hearts.new(self)
var air_t := 0.0
var spin := 0.0                # how far the wheel has turned
var lost_mag := 0.0
var mag_off := 0.0             # for a moment no road can hold the wheel
var ground_n := Vector3.UP
var last_normal := Vector3.UP
var run_shape: CollisionShape3D
var wheel_shape: CollisionShape3D
var wind_lift := 0.0
var airy: MovingPart = null    # the air that lifts belongs to this one, and walks with it
var jump_held := false
var sail := false               # for who would rather press than hold: open until the next press
var steer_lean := 0.0
var safe_t := 0.0
var perch_key := ""
var strong := false            # the Thresher's gift: a harder kick
var strength := 0.0            # charge speed, from sparks
var air_hops := 1
const OPEN_TOP := 25.0          # on magnet roads that aren't on a giant: the open road at the end
var mag_top := MAG_TOP
var open_top := OPEN_TOP
var keep := 1.0                 # the option: how strongly the wheel finds the middle of a magnet road by itself while the stick is left alone
var rope_far := 34.0
var soft := false              # a long fall turns into speed
var dry := Vector3.ZERO        # last good place out of the water
var dry_t := 0.0
var wet_t := 0.0
var skimming := false
var fell_from := -1e9          # how high the giant was that Burr has just left
var latch := false             # "roll" pressed once instead of held
var haul := false              # the rope is on a pin: it does not reel in, Burr pulls
var rope_flat := 0.0
var slack := 9.0               # how long the rope has hung loose
var tug := 0.0                 # how much this rope has been pulled since the clamp last asked
var strain := 0.0              # how near the pin is to coming out
var grip: Object = null        # the roller or the hub Burr is turning (Clamp, Hub)
signal splashed(big: bool)
signal knocked
signal tethered(on: bool)

func _init() -> void:
	collision_layer = 8; collision_mask = L_SOLID | L_RAIL | L_TREE
	platform_floor_layers = 0; platform_wall_layers = 0
	floor_snap_length = 0.0; floor_max_angle = deg_to_rad(52); safe_margin = .02; max_slides = 5
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	process_physics_priority = 10   # after the giants have moved
	run_shape = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .42; c.height = 1.36; run_shape.shape = c; run_shape.position.y = .13; add_child(run_shape)
	wheel_shape = CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = R - .03; wheel_shape.shape = s; wheel_shape.disabled = true; add_child(wheel_shape)

func _ready() -> void: add_child(hearts); Game.player = self

func put(p: Vector3, look := Vector3.ZERO, on: MovingPart = null) -> void:
	global_position = p; vel = Vector3.ZERO; ride = on; up = Vector3.UP; mag = false; lost_mag = 0.0; grounded = false; let_go(); air_t = 0.0; safe_t = 0.0
	if look.length() > .1: face = look.normalized()
	_basis(); reset_physics_interpolation()
	if cam: cam.snap()

func set_perch(t: Transform3D, on: MovingPart) -> void:
	perch_on = on; perch = (on.now.affine_inverse() * t) if on else t

func go_perch() -> void:
	var t := (perch_on.now * perch) if perch_on else perch
	put(t.origin + Vector3.UP * 1.0, -t.basis.z, perch_on); recalled.emit()

## Wedged: pushing this way and that for some seconds and getting nowhere. Then Burr hops back to the last place where it stood free. Leaning on a
## wall in one direction is no reason, and neither is standing still.
var free_at := []                # [part or null, place on it, way it looked]: the last few, some metres apart
var held_at := Vector3.ZERO      # on ride
var held_on: MovingPart = null
var push_t := 0.0
var push_l: Array[Vector3] = []  # the ways it was pushed in
var pulled := -99.0
signal pulled_free
func _wedged(wish: Vector3, dt: float) -> void:
	var here := ride.now.affine_inverse() * global_position if ride else global_position
	if rope or grip or frozen or ride != held_on or here.distance_to(held_at) > 1.1: held_at = here; held_on = ride; push_t = 0.0; push_l.clear()
	if grounded and up.y > .8 and vel.length() > 3.5 and push_t < .3 and (free_at.is_empty() or free_at[-1][0] != ride or free_at[-1][1].distance_to(here) > 3.0):
		free_at.append([ride, here, face]); if free_at.size() > 8: free_at.pop_front()
	if wish.length() < .4: return
	push_t += dt; var w := wish.normalized()
	if not push_l.any(func(q): return q.dot(w) > .5): push_l.append(w)
	if push_t < 3.2 or push_l.size() < 3: return
	var now := Time.get_ticks_msec() * .001; var far := 2.0 if now - pulled > 15.0 else 7.0; pulled = now; push_t = 0.0; push_l.clear()
	while not free_at.is_empty():
		var q: Array = free_at.pop_back(); if q[0] != null and not is_instance_valid(q[0]): continue
		var o: Vector3 = q[0].now * q[1] if q[0] else q[1]
		if o.distance_to(global_position) > far: put(o + Vector3.UP * .7, q[2], q[0]); pulled_free.emit(); return
	go_perch()

func world_vel() -> Vector3: return vel + (ride.speed_at(global_position, get_physics_process_delta_time()) if ride else Vector3.ZERO)

func _swap(to: MovingPart, dt: float) -> void:
	if to == ride: return
	if ride and to and ride.giant == to.giant and not grounded: pass
	vel = world_vel(); ride = to
	if to: vel -= to.speed_at(global_position, dt)

func _ray(a: Vector3, b: Vector3, mask := L_SOLID) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask, [get_rid()]); q.hit_back_faces = false
	return get_world_3d().direct_space_state.intersect_ray(q)

func _physics_process(dt: float) -> void:
	if frozen:      # a scene has Burr: nothing goes on by itself
		if rope or grip: let_go()
		gliding = false; aim = null; _carry(); return
	var mv := ctl.move(); var gas := ctl.strength("roll"); var lt := ctl.strength("brake")
	driving = ctl.pad and not ctl.fake.has("wish")
	var want_wheel := gas > (.06 if wheel else .15)
	if Game.set_.roll_toggle and ctl.fake.is_empty():      # press once: a wheel until the next press (on a controller a quick tap, as a long pull is the throttle)
		if ctl.hit("roll"): latch_new = not latch; latch = true if driving else not latch; press_t = 0.0
		press_t += dt
		if driving and Input.is_action_just_released("roll") and press_t < .22 and not latch_new: latch = false
		want_wheel = latch
	# the brake keeps it a wheel, and so does rolling on: on the ground until it is slow, on a magnet road for a moment
	var has_rope := rope != null or (aim != null and not mag and (not grounded or vel.length() < 4.0))
	brake = clampf((lt - .08) / .87, 0.0, 1.0) if wheel and not has_rope else 0.0
	if gas > .06: coast = .3
	elif driving and wheel and grounded and not mag and vel.length() > 6.0: coast = .12
	else: coast -= dt
	if wheel and (brake > 0.0 and grounded or driving and coast > 0.0): want_wheel = true
	var wish := _drive(mv, gas) if driving and wheel else _wish(mv)
	if not wheel or (not driving and wish.length() < .1): turn_v = 0.0
	if grip is Hub: want_wheel = true      # in there only a jump lets Burr out
	if want_wheel != wheel: _shift(want_wheel)
	var leap := ctl.hit("jump"); buffer = .15 if leap else maxf(0.0, buffer - dt)
	if grounded or mag or rope or not Game.set_.taps: sail = false
	elif leap and coyote <= 0.0: sail = hops > 0 or not sail      # a second hop opens it, a press after that closes or opens it
	jump_held = ctl.held("jump"); mag_off -= dt
	kick_t = maxf(0.0, kick_t - dt)
	charge = minf(charge_max, charge + dt * (.55 if grounded else .16) * (1.0 + strength))
	if ctl.hit("recall"): go_perch(); return
	if ctl.hit("kick") and charge >= .98: _kick(wish)
	# one press while walking; it lasts until the stick is let go, Burr stops, or it folds into the wheel
	if ctl.hit("sprint") and wish.length() > .5 and not wheel: sprint = not sprint
	if wish.length() < .5 or wheel: sprint = false
	if not grip is Hub: _tether(dt)      # its left trigger turns the machine back
	if rope and not haul: pass
	elif grip: _wind(dt)
	elif wheel and mag_off <= 0.0 and (mag or lost_mag > 0.0 or _near_mag()): _mag_move(wish, dt)
	elif wheel: _wheel_move(wish, dt)
	else: _run_move(wish, dt)
	if rope and haul: _taut(wish, dt)
	_carry()
	_water(dt); _wedged(wish, dt)
	var h := global_position.y
	if not global_position.is_finite() or maxf(absf(global_position.x), absf(global_position.z)) > 2040.0 or Game.world.lost(global_position): go_perch(); return   # past the edge of the world
	if h < Game.world.height(global_position.x, global_position.z) - 6.0: put(Vector3(global_position.x, Game.world.height(global_position.x, global_position.z) + 1.5, global_position.z), face)
	_basis()

## fast enough to break things: nearly flat out for where it rolls
func rushing() -> bool: return vel.length() > (mag_top * .84 if ride and ride.giant else 21.0)

## something has hit Burr
func knock(v: Vector3) -> void:
	if grip: let_go()
	vel += v; mag = false; lost_mag = 0.0; grounded = false; up = Vector3.UP; global_position += v.normalized() * .1; knocked.emit(); ctl.rumble(.6, .8, .2)

func _water(dt: float) -> void:
	skimming = false
	var deep := Game.world.depth(global_position)
	if ride or deep < .35:
		wet_t = 0.0; dry_t -= dt
		if grounded and not ride and deep < -.6 and dry_t < 0.0: dry_t = .4; dry = global_position
		return
	var over := global_position.y - R - Game.world.surface(global_position)
	if over > .06: wet_t = maxf(0.0, wet_t - dt); return
	var flat := Vector3(vel.x, 0, vel.z)
	if wheel and flat.length() > 11.0:
		# a fast wheel runs over water
		global_position.y = Game.world.surface(global_position) + R; skimming = true; if vel.y < -4.0: splashed.emit(false)
		vel.y = 0.0; vel -= flat.normalized() * 2.2 * dt; grounded = true; ground_n = Vector3.UP; coyote = .12; hops = air_hops; air_t = 0.0; wet_t = 0.0; return
	if over < -.5:
		if wet_t == 0.0: splashed.emit(true)
		wet_t += dt; vel = vel.move_toward(Vector3(0, -.8, 0), 40.0 * dt)
		if wet_t > .8: wet_t = 0.0; var t := dry if dry != Vector3.ZERO and Game.world.depth(dry) < 0.0 else Vector3(Game.world.start.x, 0, Game.world.start.y); put(Vector3(t.x, maxf(t.y, Game.world.height(t.x, t.z)) + .8, t.z), face); recalled.emit()

func _carry() -> void:
	if not ride: return
	if not is_instance_valid(ride): ride = null; return
	var b := ride.carry.basis.orthonormalized()
	global_position = ride.carry * global_position
	vel = b * vel; face = b * face; up = (b * up).normalized()
	if not mag and lost_mag <= 0.0: up = Vector3.UP      # over a gap it still pulls towards the road
	if cam: cam.carried(b)

var steering := 1.0             # the option: how quickly the wheel answers to the side
var turn_v := 0.0               # how fast it is turning now, radians a second
## with keys the wheel turns towards where they point
func _turn(ang: float, rate: float, dt: float) -> float:
	rate *= clampf(sqrt(steering), .75, 1.4); return clampf(ang, -rate * dt, rate * dt)

var driving := false            # a controller has the wheel: the trigger is the speed, the stick only steers
var brake := 0.0
var coast := 0.0
var latch_new := false
var press_t := 0.0
var side_in := 0.0
var bump := 0.0                 # just after a knock the wheel keeps its nose where it was, and slides on that way
## straight on, as fast as the trigger says; the stick turns the way ahead
func _drive(mv: Vector2, gas: float) -> Vector3:
	side_in = signf(mv.x) * pow(minf(absf(mv.x), 1.0), 1.7)
	var h := face - up * face.dot(up); h = h.normalized() if h.length() > .05 else Vector3.ZERO
	if not grounded and not mag: return (h * gas + h.cross(up) * side_in * .8).limit_length(1.0)
	return h * (0.0 if gas < .06 else maxf(.12, clampf((gas - .06) / .86, 0.0, 1.0)))
## the stick's own turn, eased in and out
func _steer(rate: float, dt: float) -> float:
	var want := -side_in * rate * .82 * steering
	turn_v = move_toward(turn_v, want, (11.0 if absf(want) > absf(turn_v) else 26.0) * dt); return turn_v * dt

func _wish(mv: Vector2) -> Vector3:
	if ctl.fake.has("wish"): var w: Vector3 = ctl.fake.wish; return (w - up * w.dot(up)).limit_length(1.0)
	if mv.length() < .01: return Vector3.ZERO
	var vw := cam.steer(up); var f := -vw.z; var r := vw.x
	f = (f - up * f.dot(up)); r = (r - up * r.dot(up))
	if f.length() < .05: f = vw.y - up * vw.y.dot(up)
	return (f.normalized() * -mv.y + r.normalized() * mv.x).limit_length(1.0)

## for a scene: on its legs, holding nothing
func to_legs() -> void:
	let_go(); gliding = false; mag = false; lost_mag = 0.0; up = Vector3.UP; latch = false
	if wheel: _shift(false)

func _shift(w: bool) -> void:
	wheel = w
	run_shape.disabled = w; wheel_shape.disabled = not w
	if w and grounded: pass
	elif not w:
		mag = false; lost_mag = 0.0; up = Vector3.UP
		# room for the legs
		var hit := _ray(global_position, global_position - Vector3.UP * .75)
		if hit: global_position = hit.position + Vector3.UP * .58
	shifted.emit(w)

func _kick(wish: Vector3) -> void:
	charge = maxf(0.0, charge - 1.0); kick_t = .42
	var d := wish if wish.length() > .2 else face
	d = (d - up * d.dot(up)).normalized(); d = _toward_mite(d)
	var along := maxf(0.0, vel.dot(d)); var v := vel.dot(up)
	vel = d * minf(along + (KICK * 1.3 if strong else KICK), 52.0) + up * maxf(v, 2.5 if not grounded else 0.0)
	face = d; kicked.emit()
	ctl.rumble(.5, .7, .16)

## a kick that nearly points at a mite goes to it
func _toward_mite(d: Vector3) -> Vector3:
	var best := d; var near := 5.0; var all := []
	if Game.main and "levels" in Game.main: for id in Game.main.levels: all += Game.main.levels[id].mites
	for m: Mite in all:
		if not m.alive: continue
		var v := m.at() - global_position; var l := v.length(); if l > near or l < .1: continue
		v = v - up * v.dot(up); if v.length() > .1 and v.normalized().dot(d) > .6: best = v.normalized(); near = l
	return best
var sprint := false

# --- on two legs --------------------------------------------------------------
func _run_move(wish: Vector3, dt: float) -> void:
	up = Vector3.UP
	var flat := Vector3(vel.x, 0, vel.z); var top := SPRINT if sprint else RUN
	if grounded:
		if flat.length() > top + .5: flat = flat.move_toward(wish * top, 26.0 * dt)
		else: flat = flat.move_toward(wish * top, RUN_ACC * dt)
	else:
		var keep := maxf(flat.length(), top)
		if gliding: keep = maxf(top, move_toward(flat.length(), GLIDE * clampf(.45 + wish.length() * .55, 0, 1), 14.0 * dt))      # the jets push: it picks up to its own pace, whatever the jump was
		flat += wish * (30.0 if gliding else 34.0) * dt
		if flat.length() > keep: flat = flat.normalized() * keep
		if wish.length() < .1: flat = flat.move_toward(Vector3.ZERO, 5.0 * dt)
	var vy := vel.y
	gliding = can_glide and not grounded and (jump_held or sail) and air_t > .28 and vy < 1.0 + wind_lift
	var g := GRAV * (1.0 if (jump_held and vy > 0.0) or vy < 0.0 else 1.9)
	if absf(vy) < 1.6 and jump_held: g *= .6
	if gliding: vy = move_toward(vy, lerpf(-SINK, -2.1, clampf(wind_lift * .5, 0, 1)) + wind_lift, 46.0 * dt); hops = 0 if hops == 0 else hops
	else: vy = maxf(vy - g * dt, -FALL_MAX)
	if grounded and vy < 0.0: vy = -2.0
	vel = Vector3(flat.x, vy, flat.z)
	_jumps(dt)
	if wish.length() > .1 and flat.length() > .6: face = face.slerp(flat.normalized(), 1.0 - exp(-14.0 * dt)).normalized() if face.dot(flat.normalized()) > -.98 and face.distance_squared_to(flat.normalized()) > 1e-6 else flat.normalized()
	_slide(dt, .5)

func _jumps(_dt: float) -> void:
	if buffer <= 0.0: return
	if grounded or coyote > 0.0:
		vel += up * (JUMP - minf(0.0, vel.dot(up)) - maxf(0.0, vel.dot(up)) * .6); buffer = 0.0; coyote = 0.0; grounded = false; mag = false; lost_mag = 0.0; hopped.emit(false); air_t = 0.0
	elif hops > 0:
		hops -= 1; vel.y = maxf(vel.y, 0.0) * .3 + HOP; buffer = 0.0; hopped.emit(true); air_t = 0.0

func _slide(dt: float, snap: float) -> void:
	var was := grounded; var fall := -vel.dot(Vector3.UP); var into := vel
	up_direction = Vector3.UP
	floor_snap_length = snap if was and vel.y <= .5 else 0.0
	velocity = vel; move_and_slide(); var after := velocity
	if was and vel.y <= .5 and is_on_wall() and _step_up(dt): after = Vector3(vel.x, minf(after.y, 0.0), vel.z); grounded = true; ground_n = Vector3.UP; last_normal = ground_n; vel = after; coyote = .12; hops = air_hops; air_t = 0.0; return
	grounded = is_on_floor()
	if grounded:
		ground_n = get_floor_normal(); last_normal = ground_n
		_stand_on(dt)
		vel = after if ride == null else vel
		if ride: vel = Vector3(after.x, after.y, after.z)
		coyote = .12; hops = air_hops; air_t = 0.0; gliding = false
		if not was: _soft(fall); landed.emit(_blow(into, fall))
	else:
		vel = after; coyote = maxf(0.0, coyote - dt); air_t += dt
		_air_ride(dt)

## over a kerb or a stair without a jump
const STAIR := .52
func _step_up(dt: float) -> bool:
	var go := Vector3(vel.x, 0, vel.z); if go.length() < .2: return false
	go = go.normalized() * maxf(go.length() * dt, .26); var t := global_transform
	if test_move(t, Vector3.UP * STAIR): return false
	t.origin += Vector3.UP * STAIR
	var k := KinematicCollision3D.new()
	if test_move(t, go, k):      # leaning on a wall or a handrail beside the stair: along it, then
		var n := k.get_normal().slide(Vector3.UP); if absf(k.get_normal().y) > .4 or n.length() < .1: return false
		go = go.slide(n.normalized()); if go.length() < .05: return false
		go = go.normalized() * maxf(go.length(), .2) + n.normalized() * .02
		if test_move(t, go): return false
	t.origin += go; k = KinematicCollision3D.new()
	if not test_move(t, Vector3.DOWN * (STAIR + .05), k) or k.get_normal().y < .7: return false
	var to := t.origin + k.get_travel(); if to.y - global_position.y < .03: return false
	global_position = to; return true

## what the wheel met is the edge of something low with a level top
func _edge(at: Vector3, n: Vector3) -> bool:
	var o := at + Vector3(vel.x, 0, vel.z).normalized() * .08; var h := _ray(o + Vector3.UP * .4, o - Vector3.UP * .15); return not h.is_empty() and h.normal.dot(ground_n) > .96 and h.normal.dot(n) < .95

## how hard a landing is: what goes into the ground, not what goes along it. Down a slope it is a touch, against one it is a knock
func _blow(into: Vector3, fall: float) -> float: return clampf(-into.dot(ground_n), 0.0, maxf(fall, 0.0) + 4.0)

func _soft(fall: float) -> void:
	if soft and wheel and fall > 12.0: vel += face * minf((fall - 12.0) * .55, 14.0)

func _stand_on(dt: float) -> void:
	var on: MovingPart = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c is MovingPart: on = MovingPart.under(c)
	if on == null:
		var hit := _ray(global_position, global_position - Vector3.UP * 1.4)
		if hit and hit.collider is MovingPart: on = hit.collider
	if on != ride: velocity = velocity; _swap(on, dt); velocity = vel

func _air_ride(dt: float) -> void:
	# in the air close to a giant you keep moving with it; far away you do not
	if ride and ride != airy and global_position.distance_to(ride.now.origin) > (95.0 if ride.giant and ride.giant.id == "widow" else 55.0):      # her needle stands far out: a hop there is still a hop on her
		_swap(null, dt)

## the way the wheel looks: along its path, but a knock does not swing it round at once
func _nose(to: Vector3, dt: float) -> void:
	bump -= dt; if not driving: face = to; return
	var a := face.slide(Vector3.UP).signed_angle_to(to.slide(Vector3.UP), Vector3.UP); var r := 6.0 if bump <= 0.0 else 2.5 if absf(a) < 1.0 else 0.0
	face = to if absf(a) <= r * dt else face.rotated(Vector3.UP, clampf(a, -r * dt, r * dt)).normalized()

# --- as a wheel, on ordinary ground ---------------------------------------------
func _wheel_move(wish: Vector3, dt: float) -> void:
	up = Vector3.UP; gliding = false
	var n := ground_n if grounded else Vector3.UP
	if grounded:
		var v := vel - n * vel.dot(n); var sp := v.length()
		var dir := v / sp if sp > .5 else face
		var w := wish - n * wish.dot(n)
		if driving: var r2 := _steer(lerpf(4.0, 1.5, clampf(sp / 30.0, 0, 1)), dt); v = v.rotated(n, r2); dir = dir.rotated(n, r2); w = w.rotated(n, r2); face = face.rotated(Vector3.UP, r2); steer_lean = lerpf(steer_lean, side_in * -clampf(sp / 16.0, 0, 1), 1.0 - exp(-7.0 * dt))
		v += (Vector3.DOWN - n * Vector3.DOWN.dot(n)) * GRAV * .8 * dt    # hills pull
		var nose := (face - n * face.dot(n)).normalized(); var back := driving and nose.length() > .5 and v.dot(nose) < -.1
		if back: v = v.move_toward(Vector3.ZERO, 22.0 * dt); dir = nose; sp = 0.0      # knocked or rolling back: it does not turn round by itself
		elif driving and bump > 0.0 and sp > .5 and nose.length() > .5: v = v.rotated(n, clampf(dir.signed_angle_to(nose, n), -4.0 * dt, 4.0 * dt)); dir = v.normalized()
		if w.length() > .1:
			var wd := w.normalized(); var dot := dir.dot(wd)
			if sp < 3.0 or dot > -.55:
				# steer: turn the speed, sharper when slow
				var rate := lerpf(4.6, 1.75, clampf(sp / 32.0, 0, 1))
				var ang := dir.signed_angle_to(wd, n); var turn := 0.0 if driving else _turn(ang, rate, dt)
				v = v.rotated(n, turn); dir = dir.rotated(n, turn)
				if not driving: steer_lean = lerpf(steer_lean, clampf(ang * 1.4, -1, 1) * clampf(sp / 16.0, 0, 1), 1.0 - exp(-7.0 * dt))
				var aim_sp := WHEEL_TOP * w.length()      # half a trigger is half the speed
				if sp < aim_sp: v += dir * minf(WHEEL_ACC * (lerpf(.55, 1.0, w.length()) if driving else w.length()) * (1.0 - .55 * sp / WHEEL_TOP) * dt, aim_sp - sp + .05)
				elif driving and sp < WHEEL_TOP + 1.0: v = v.move_toward(dir * aim_sp, 5.0 * dt)
			else: v = v.move_toward(Vector3.ZERO, 34.0 * dt)
		elif not driving: steer_lean = lerpf(steer_lean, 0.0, 1.0 - exp(-7.0 * dt))
		if brake > 0.0: v = v.move_toward(Vector3.ZERO, BRAKE * brake * dt)
		sp = v.length()
		var drag := .25 + (sp - WHEEL_TOP) * .16 if sp > WHEEL_TOP else (.35 if w.length() > .1 else (3.2 if driving else 2.2))
		v = v.move_toward(Vector3.ZERO, drag * dt)
		vel = v
		if v.length() > .6 and not back: _nose(v.normalized(), dt)
	else:
		var flat := Vector3(vel.x, 0, vel.z); var sp2 := flat.length()
		flat += wish * 15.0 * dt
		if flat.length() > maxf(sp2, 14.0): flat = flat.normalized() * maxf(sp2, 14.0)
		vel = Vector3(flat.x, maxf(vel.y - GRAV * dt, -FALL_MAX * 1.2), flat.z)
		if flat.length() > .6: _nose(flat.normalized(), dt)
		steer_lean = lerpf(steer_lean, 0.0, 1.0 - exp(-5.0 * dt))
	_jumps(dt)
	# move, keeping the speed over crests and through dips
	var was := grounded; var into := vel; var fall := -vel.y
	var left := vel * dt; grounded = false; var got := false
	for i in 4:
		var c := move_and_collide(left, false, .02, true)
		if not c: break
		var cn := c.get_normal(); left = c.get_remainder()
		if was and cn.y < .97 and _edge(c.get_position(), cn) and _step_up(dt): vel *= .985; got = true; break      # a kerb is a bump, not a ramp and not a wall
		if cn.dot(Vector3.UP) > .55:
			got = true; ground_n = cn
			var s := vel.length(); var flatv := vel - cn * vel.dot(cn)
			if was: flatv = flatv.normalized() * lerpf(flatv.length(), s, .9) if flatv.length() > .1 else flatv
			vel = flatv
			var cc := c.get_collider(); _swap(MovingPart.under(cc), dt)
		else:
			var hit := -vel.dot(cn); vel -= cn * vel.dot(cn) * (1.12 if driving else 1.25); bump = .4
			if hit > 9.0: landed.emit(hit); ctl.rumble(.4, .8, .18)
		left = left - cn * left.dot(cn)
	if not got and was and vel.dot(ground_n) < 2.0:
		# stay down over small bumps, let real jumps fly
		var reach := R + .12 + clampf(vel.length() * dt * .55, 0, .35)
		var h := _ray(global_position, global_position - ground_n * reach)
		if h and h.normal.dot(Vector3.UP) > .55 and h.normal.dot(ground_n) > .9:
			global_position = h.position + h.normal * R; ground_n = h.normal; got = true
			var s2 := vel.length(); vel = (vel - h.normal * vel.dot(h.normal)).normalized() * s2
	if got:
		grounded = true; coyote = .12; hops = air_hops; air_t = 0.0
		if not was and into.length() > 1.0: _soft(fall); landed.emit(_blow(into, fall))
	else: coyote = maxf(0.0, coyote - dt); air_t += dt; _air_ride(dt)
	spin += vel.length() * dt / R

# --- as a wheel, on a magnet road ------------------------------------------------
func _near_mag() -> Dictionary:
	if vel.dot(up) > 6.0 and air_t < .2 and not grounded: return {}
	var reach := R + (.35 if grounded else (.45 if lost_mag > 0.0 else .85))
	var f := vel.normalized() if vel.length() > 1.0 else face
	for d in [-up, f, (f - up).normalized(), up, f.cross(up), up.cross(f)]:
		var h := _ray(global_position, global_position + d * reach, L_MAG)
		if h and vel.dot(h.normal) < 3.0: return h
	return {}

## how far the middle of the road is to the right of this place, looking along `f`; INF where the road has no edges to go by (a drum, a wide deck, a fork)
func _middle(o: Vector3, n: Vector3, f: Vector3) -> float:
	var r := f.cross(n).normalized(); var edge := [0.0, 0.0]
	for s in 2:
		var d := r * (1.0 if s == 0 else -1.0); var a := 0.0; var b := 6.0
		if _ray(o + d * b + n * 1.2, o + d * b - n * 1.6, L_MAG): return INF
		for i in 4:
			var c := (a + b) * .5
			if _ray(o + d * c + n * 1.2, o + d * c - n * 1.6, L_MAG): a = c
			else: b = c
		edge[s] = (a + b) * .5
	return (edge[0] - edge[1]) * .5 if edge[0] + edge[1] > 1.6 and edge[0] + edge[1] < 9.0 else INF

var kept := 0.0
## a light hand on the wheel: it aims a little way ahead at the middle of the road, and lets go as soon as the stick says something
func _keep_to(dir: Vector3, sp: float, dt: float) -> float:
	var free := keep * (1.0 - smoothstep(.12, .55, absf(side_in))) * smoothstep(2.0, 6.0, sp); var want := 0.0
	if free > .01:
		var ahead := 3.0 + sp * .22; var o := global_position + dir * ahead; var h := _ray(o + up * 2.5, o - up * 4.0, L_MAG)
		if h:
			var x := _middle(h.position, h.normal, dir)
			if x != INF: want = -clampf(atan2(x, ahead) * 2.6, -.75, .75) * free
	kept = lerpf(kept, want, 1.0 - exp(-9.0 * dt)); return kept * dt

func _mag_move(wish: Vector3, dt: float) -> void:
	gliding = false
	if not mag:
		var h := _near_mag()
		if not h:
			if lost_mag > 0.0: _mag_float(dt)
			else: _wheel_move(wish, dt)
			return
		lost_mag = 0.0
		mag = true; _swap(h.collider, dt)
		var s := vel.length(); var hard := -vel.dot(h.normal); up = h.normal
		vel = vel - up * vel.dot(up); vel = vel.normalized() * lerpf(vel.length(), s, .6) if vel.length() > .2 else vel
		if absf(up.y) < .7 and vel.length() < maxf(.5, s * .2): vel = Vector3.UP.slide(up).normalized() * maxf(s * .6, 1.0); face = vel.normalized()      # square into a wall: the speed turns up it
		landed.emit(hard); ctl.rumble(.25, .35, .08); global_position = h.position + up * R
	var top := mag_top if ride and ride.giant else open_top; var sp := vel.length(); var dir := vel / sp if sp > .5 else (face - up * face.dot(up)).normalized()
	var w := wish - up * wish.dot(up)
	if driving: var r2 := _steer(lerpf(3.6, 1.7, clampf(sp / 24.0, 0, 1)), dt) + _keep_to(dir, sp, dt); vel = vel.rotated(up, r2); dir = dir.rotated(up, r2); w = w.rotated(up, r2); face = face.rotated(up, r2); steer_lean = lerpf(steer_lean, side_in * -clampf(sp / 16.0, 0, 1), 1.0 - exp(-7.0 * dt))
	if w.length() > .1:
		var wd := w.normalized(); var rate := lerpf(5.2, 2.3, clampf(sp / 30.0, 0, 1))
		if sp < 3.0 or dir.dot(wd) > -.6:
			var ang := dir.signed_angle_to(wd, up); var turn := 0.0 if driving else _turn(ang, rate, dt)
			vel = vel.rotated(up, turn); dir = dir.rotated(up, turn)
			if not driving: steer_lean = lerpf(steer_lean, clampf(ang * 1.2, -1, 1) * clampf(sp / 16.0, 0, 1), 1.0 - exp(-7.0 * dt))
			var aim_sp := top * w.length()
			if sp < aim_sp: vel += dir * minf(21.0 * (lerpf(.6, 1.0, w.length()) if driving else w.length()) * (1.0 - .5 * sp / top) * dt, aim_sp - sp + GRAV * .22 * dt)
			elif driving: vel = vel.move_toward(dir * aim_sp, 9.0 * dt)
		else: vel = vel.move_toward(Vector3.ZERO, 38.0 * dt)
	else:
		vel = vel.move_toward(Vector3.ZERO, 6.0 * dt)
		if not driving: steer_lean = lerpf(steer_lean, 0.0, 1.0 - exp(-7.0 * dt))
	if brake > 0.0: vel = vel.move_toward(Vector3.ZERO, BRAKE * brake * dt)
	if brake < .3 or vel.length() > .5: vel += (Vector3.DOWN - up * Vector3.DOWN.dot(up)) * GRAV * .22 * dt      # a held brake holds, even on a wall
	if vel.length() > top: vel = vel.move_toward(vel.normalized() * top, (4.0 + (vel.length() - top) * .5) * dt)
	if buffer > 0.0:
		buffer = 0.0; hopped.emit(false); mag = false; grounded = false; air_t = 0.0; hops = air_hops
		vel += up * 9.0; global_position += up * .15; up = Vector3.UP; return
	# small steps, so a tight drum is followed exactly
	var steps := clampi(int(ceil(vel.length() * dt / .16)), 1, 8); var held := true
	for i in steps:
		var m := vel * dt / steps; var f := m.normalized() if m.length() > .0001 else dir
		# something solid in the way?
		var ahead := _ray(global_position, global_position + f * (R + m.length()), L_SOLID | L_RAIL)
		if ahead and ahead.normal.dot(up) < .5:
			if ahead.collider.collision_layer & L_MAG and _is_mag(ahead): _lean_to(ahead); continue
			if Game.has("trace"): print("HIT ", ahead.collider, " ", ahead.collider.get_path(), " ", ahead.position)
			vel -= ahead.normal * vel.dot(ahead.normal) * 1.2; landed.emit(6.0); m = Vector3.ZERO
		global_position += m
		var h := _ray(global_position + up * .15, global_position - up * (R + .55), L_MAG)
		if not h: h = _ray(global_position + f * .1, global_position + (f * .35 - up).normalized() * (R + .8), L_MAG)
		if not h and up.y > .6 and _ray(global_position, global_position - up * (R + .3), L_SOLID): held = false; break      # the road ends on solid ground: on over that, and not round the road's edge inside it
		if not h: h = _ray(global_position - up * (R + .25) + f * .1, global_position - up * (R + .25) - f * 1.1, L_MAG)   # over an edge
		if not h: held = false; break
		_lean_to(h)
		if h.collider != ride: var kept := vel; _swap(h.collider, dt); vel = kept - up * kept.dot(up)      # from one road straight on to the next, the wheel keeps its speed along the road: a knee that swings must not fling it
	spin += vel.length() * dt / R
	if held:
		grounded = true; ground_n = up; coyote = .1; hops = air_hops; air_t = 0.0
	else:
		# over a gap: the magnet keeps pulling for a moment
		mag = false; grounded = false; coyote = .12; air_t = 0.0; hops = air_hops; lost_mag = .45 * maxf(1.0, 25.0 / top)      # slower wheels need longer over the same gap
	if vel.length() > .6: face = vel.normalized()

func _mag_float(dt: float) -> void:
	lost_mag -= dt; coyote = maxf(0.0, coyote - dt); air_t += dt
	if buffer > 0.0: lost_mag = 0.0; up = Vector3.UP; _jumps(dt); return
	vel -= up * 48.0 * clampf(pow(vel.length() / 25.0, 2.0), .3, 1.0) * dt      # the same curve through the air at any speed: slower wheels were pulled into the far edge
	var c := move_and_collide(vel * dt)
	if c and c.get_collider().collision_layer & L_MAG and vel.length() > 1.0:      # the next piece of road begins a little higher: over its lip
		var f := vel.slide(up).normalized(); var h := _ray(global_position + up * .5 + f * (R + .25), global_position - up * (R + .3) + f * (R + .25), L_MAG)
		if h and h.normal.dot(up) > .55: vel = vel.slide(up); _lean_to(h); mag = true; lost_mag = 0.0; if h.collider != ride: _swap(h.collider, dt)
		if mag: return
	if c and not (c.get_collider().collision_layer & L_MAG): vel = vel.slide(c.get_normal()); lost_mag = minf(lost_mag, .1)
	elif c and lost_mag < .33: vel = vel.slide(c.get_normal()); move_and_collide(c.get_remainder().slide(c.get_normal()))   # hanging on the edge of a road: slip along it
	if lost_mag <= 0.0: up = Vector3.UP; _air_ride(dt)

func _is_mag(h: Dictionary) -> bool:
	var q := _ray(h.position + h.normal * .2, h.position - h.normal * .2, L_MAG); return not q.is_empty()

func _lean_to(h: Dictionary) -> void:
	var n: Vector3 = h.normal
	if n.dot(up) < .9999:
		var ax := up.cross(n)
		if ax.length() > .0001: vel = vel.rotated(ax.normalized(), up.angle_to(n))
	up = n; vel -= up * vel.dot(up)
	global_position = h.position + up * R

# --- the tether --------------------------------------------------------------------
func _tether(dt: float) -> void:
	if not can_tether: aim = null; return
	aim = null if rope else _find_anchor()
	var hold := ctl.strength("tether") > .3 or (ctl.pad and ctl.strength("brake") > .3 and brake == 0.0)      # on legs and in the air the brake finger throws the rope
	var raw := hold
	if Game.set_.taps: hold = raw and not _was_hold if rope == null else not (raw and not _was_hold)      # one press throws it, the next lets go
	if rope == null:
		if hold and aim and not _was_hold:
			grip = null; rope = aim; rope_len = global_position.distance_to(rope.global_position); haul = rope.has_meta("pull"); ctl.rumble(.3, .1, .08); tug = 0.0; strain = 0.0; slack = 9.0
			if haul: var fl := rope.global_position - global_position; rope_flat = maxf((fl - up * fl.dot(up)).length(), 1.3)
			else: mag = false; up = Vector3.UP; grounded = false
			tethered.emit(true)
	_was_hold = raw
	if rope == null: return
	if haul:
		if not hold: let_go()
		return
	var part := _part_of(rope)
	if part != ride: _swap(part, dt)
	var a: Vector3 = (part.seen * part.now.affine_inverse() * rope.global_position) if part else rope.global_position
	var pulled := rope.has_meta("ride")      # a rope that hauls Burr up by itself: hang on
	if not hold or global_position.distance_to(a) < 1.6 and not pulled:
		rope = null; tethered.emit(false); vel += Vector3.UP * 4.5; hops = air_hops; air_t = 0.0; return
	rope_len = maxf(2.0 if pulled else 1.2, rope_len - 15.0 * dt)
	vel.y -= GRAV * .75 * dt
	vel += _wish(ctl.move()) * 16.0 * dt      # leaning into the swing
	var to := a - global_position; var d := to.length(); var n := to / d
	if d > rope_len:
		var out := -vel.dot(n); if out > -14.0: vel += n * (out + minf((d - rope_len) / dt * .35 + 8.0, 22.0))
	vel = vel.limit_length(minf(34.0, 9.0 + d * 2.2))   # calmer near the hook, or you whip round it
	velocity = vel; up_direction = Vector3.UP; floor_snap_length = 0.0; move_and_slide(); vel = velocity; grounded = false; air_t += dt
	var fl := Vector3(vel.x, 0, vel.z); if fl.length() > 1.0: face = fl.normalized()
var _was_hold := false

## the rope is on a pin: walk or roll away and it goes taut
func _taut(wish: Vector3, dt: float) -> void:
	var part := _part_of(rope); var a: Vector3 = (part.seen * part.now.affine_inverse() * rope.global_position) if part else rope.global_position; var d := a - global_position; var lim := rope_len + .25
	if grounded: d -= up * d.dot(up); lim = rope_flat + .25
	var l := d.length(); if l < .2: return
	var n := d / l
	if rope.has_meta("tow"):      # something that comes along: Burr goes at its pace and is never dragged, not even off a bank
		var away := -vel.dot(n); var pace: float = rope.get_meta("tow"); pace *= 1.0 - .25 * smoothstep(4.5, 7.0, l); if grounded and l > 3.0 and away > pace: vel *= pace / away
		if l > 11.0: let_go()
		return
	if l > lim - .3: tug += dt * (1.15 * clampf(-wish.dot(n), 0.0, 1.0) if grounded else .8)
	if l < lim: slack += dt; return
	var out := -vel.dot(n); if out > 3.0 and slack > .1: tug += (out - 3.0) * .17      # a running start tears it out at once
	slack = 0.0
	if out > 0.0: vel += n * (out - minf(out, 2.6 if grounded else 0.0))
	move_and_collide(n * minf(l - lim, 30.0 * dt))
	if wheel and grounded: spin += -wish.dot(n) * 11.0 * dt / R

## holding on to a roller, turning it
func take(c: Object) -> void: grip = c; _swap(c.on, get_physics_process_delta_time()); vel = Vector3.ZERO
func let_go() -> void:
	var had := rope != null; rope = null; haul = false; strain = 0.0; grip = null; if had: tethered.emit(false)
func wish_now() -> Vector3: return _drive(ctl.move(), ctl.strength("roll")) if driving and wheel else _wish(ctl.move())
func _wind(dt: float) -> void:
	var s: Transform3D = grip.on.seen * grip.seat(grip.side); vel = Vector3.ZERO; global_position = global_position.lerp(s.origin, 1.0 - exp(-18.0 * dt)); up = s.basis.y if mag or s.basis.y.y < .6 else Vector3.UP; face = -s.basis.z
	grounded = true; ground_n = up; coyote = .12; hops = air_hops; air_t = 0.0; steer_lean = lerpf(steer_lean, 0.0, 1.0 - exp(-7.0 * dt)); spin += grip.turning() * dt * 9.0
	if buffer > 0.0: let_go(); vel = -face * 5.0; _jumps(dt)

func _part_of(n: Node) -> MovingPart:
	while n: if n is MovingPart: return n
	else: n = n.get_parent()
	return null

func _find_anchor() -> Node3D:
	var best: Node3D = null; var bs := .55; var e := cam.eye(); var f := -cam.view.z
	for a: Node3D in get_tree().get_nodes_in_group("anchor"):
		var d := a.global_position - global_position; var l := d.length()
		var pin := a.has_meta("pull")
		if l > (13.0 if pin else rope_far) or l < (1.2 if pin else 3.0): continue
		var s := f.dot((a.global_position - e).normalized()) - l * (.0008 if a.has_meta("tow") else .004)      # of two crates the one that is looked at, not the nearer
		if s > bs:
			var h := _ray(global_position + Vector3.UP * .4, a.global_position - d.normalized() * .8)
			if not h: bs = s; best = a
	return best

func _basis() -> void:
	var f := face - up * face.dot(up)
	if f.length() < .01: f = up.cross(Vector3.RIGHT)
	global_basis = Basis.looking_at(f.normalized(), up)
