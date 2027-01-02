class_name CamRig
extends Node3D
## The camera. Looks where you ask, swings in behind a fast wheel by itself, and leans with the magnet roads.

var p: Player
var ctl: Controls
var cam: Camera3D
var yaw := 0.0
var pitch := -.22
var frame := Basis.IDENTITY     # its idea of "up"
var view := Basis.IDENTITY      # for steering
var dist := 5.2
var shake := 0.0
var idle := 9.0                 # since the player last turned it
var sens := 1.0
var pad_sens := 1.0
var invert := false
var invert_x := false
var rush := 1.0                # how much speed widens the view
var auto := 1.0
var kick := 0.0
var target := Vector3.ZERO
var held: Callable              # a cutscene may take the camera
var clock := 0.0
var glance := Vector3.ZERO     # something worth a look, for a moment; the player's own turn ends it
var glance_t := 0.0
var fov := 68.0
var shake_scale := 1.0

func _init(player: Player, controls: Controls) -> void: p = player; ctl = controls; player.cam = self

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam = Camera3D.new(); cam.far = 7000; cam.near = .08; cam.fov = fov; add_child(cam); cam.current = true
	p.landed.connect(func(s):
		if s > 9.0: shake = maxf(shake, clampf((s - 9.0) / 60.0, 0, .3))
		if s > 5.0: dip_v -= clampf((s - 3.0) * .2, 0, 4.5))
	p.kicked.connect(func(): kick = 1.0)
	var sh := SphereShape3D.new(); sh.radius = .22; q2.shape = sh; q2.collision_mask = 1; q2.exclude = [p.get_rid()]; q3.collision_mask = 1; q3.exclude = q2.exclude; snap()

## how far the view leans with a magnet road: all the way, half, or not at all
func _tilted(u: Vector3) -> Vector3:
	if tilt >= 1.0: return u
	var ax := Vector3.UP.cross(u); return Vector3.UP if tilt <= 0.0 or ax.length() < .02 and u.y > 0.0 else Vector3.UP.rotated(ax.normalized() if ax.length() > .02 else view.x, Vector3.UP.angle_to(u) * tilt)
var tilt := 1.0
## what the stick means: when the view leans less than the road, as if it leaned all the way
func steer(u: Vector3) -> Basis:
	if tilt >= 1.0 or not p.mag: return view
	var ax := frame.y.cross(u); return Basis((ax.normalized() if ax.length() > .02 else view.x), frame.y.angle_to(u)) * view if frame.y.dot(u) < .9998 else view
func eye() -> Vector3: return cam.global_position

func snap() -> void:
	frame = Basis.IDENTITY; yaw = atan2(-p.face.x, -p.face.z); pitch = -.2; target = p.global_position + Vector3.UP * .5; _view()
	dist = 5.4; _near = 1.0; _lift = 0.0; round_to = 0.0; round_in = 0.0; if not (is_inside_tree() and p.is_inside_tree()): return
	# a fresh start with a post or a wall right behind: begin on a side that has room
	var ss := p.get_world_3d().direct_space_state; q2.transform = Transform3D(Basis.IDENTITY, target); var way := view.z * dist + view.x * .35; var best := _clear(ss, way)
	if best * dist < 2.8:
		var turn := 0.0; var high := 0.0
		for h: float in [0.0, .5]: for a: float in [0.0, .35, -.35, .7, -.7, 1.1, -1.1, 1.5, -1.5, 2.2, -2.2]:
			var k := _clear(ss, way.rotated(view.x, -h).rotated(Vector3.UP, a)) - absf(a) * .1 - h * .3
			if k > best + .1: best = k; turn = a; high = h
		yaw += turn; pitch -= high; _view()
	_near = _clear(ss, view.z * dist + view.x * .35)

func carried(b: Basis) -> void: frame = (b * frame).orthonormalized()

func _view() -> void: view = frame * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)

func _process(dt: float) -> void:
	clock += dt
	if held.is_valid(): ctl.take_mouse(); Game.main.burr.show_by(1.0); held.call(cam, dt); return
	var m := ctl.take_mouse() * .0022 * sens; var l := ctl.look(); l = l * l.length()
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: m = Vector2.ZERO
	var iy := -1.0 if invert else 1.0
	yaw -= (m.x + l.x * 3.1 * pad_sens * dt) * (-1.0 if invert_x else 1.0); pitch -= (m.y + l.y * 2.3 * pad_sens * dt) * iy
	idle = 0.0 if m.length() > .0004 or l.length() > .02 else idle + dt
	# lean the whole frame towards the surface while on a magnet road
	var uw := _tilted(p.up) if p.mag else Vector3.UP
	var fu := frame.y
	if fu.dot(uw) < .99999:
		var ax := fu.cross(uw); if ax.length() < .001: ax = view.x
		var q := Quaternion(ax.normalized(), fu.angle_to(uw) * (1.0 - exp(-(5.5 if p.mag else 3.2) * dt)))
		frame = Basis(q) * frame
	frame = frame.orthonormalized()
	var sp := p.vel.length(); if idle == 0.0 or p.mag: glance_t = 0.0
	if glance_t > 0.0:
		glance_t -= dt; var gd := (frame.inverse() * (glance - target)).normalized(); var gk := 1.0 - exp(-1.8 * dt)
		yaw += wrapf(atan2(-gd.x, -gd.z) - yaw, -PI, PI) * gk; pitch = lerpf(pitch, clampf(asin(gd.y) - .08, -.4, .7) if glance_t > 1.0 else -.2, gk)   # and back down
	elif p.wheel and sp > 5.0 and idle > .35:
		var f := frame.inverse() * p.face; var ty := atan2(-f.x, -f.z) if Vector2(f.x, f.z).length() > .4 else yaw      # straight up a wall seen level: nothing to swing to
		var k := auto * (1.0 - exp(-clampf(sp / 9.0, .4, 2.6) * clampf((idle - .35) * 1.5, 0, 1) * dt))
		var diff := wrapf(ty - yaw, -PI, PI)
		if p.driving or absf(diff) < 2.6: yaw += clampf(diff * k, -3.4 * dt, 3.4 * dt)      # quick, but never a whip
		var tp := clampf(asin(clampf(f.y, -1, 1)) * .55 - .16, -.9, .5); pitch = lerpf(pitch, tp, k * .7)
	elif ctl.hit("recentre"): var f2 := frame.inverse() * p.face; yaw = atan2(-f2.x, -f2.z); pitch = -.2
	pitch = clampf(pitch, -1.35, 1.1); _view()
	var pos := p.get_global_transform_interpolated().origin
	var want := pos + frame.y * (.62 if p.wheel else .8)
	# sideways instantly, up and down softly, so hops don't rattle the picture
	var dv := want - target; var vert := frame.y * dv.dot(frame.y)
	target += dv - vert + vert * (1.0 - exp(-(16.0 if absf(vert.length()) > 1.6 or p.mag else 9.0) * dt))
	var dwant := (6.4 if p.wheel else 5.4) + clampf(sp - 10.0, 0, 26) * .06
	dist = lerpf(dist, dwant, 1.0 - exp(-3.0 * dt))
	var back := view.z; var side := view.x * .35
	var ss := p.get_world_3d().direct_space_state
	q2.transform = Transform3D(Basis.IDENTITY, target)
	# looking up with the ground behind: ride over it rather than squeeze up against Burr
	var lift := 0.0; var free := _clear(ss, back * dist + side)
	var body_ := pos + p.up * .1; var low: bool = not p.mag and sp < 12.0 and _hidden(ss, body_, target + (back * dist + side) * free)      # a beam or a rail in front of Burr
	if low:
		for l2: float in [.2, .35, .5, .7, .9]:
			var b2 := back.rotated(view.x, -l2) * dist + side; var k2 := _clear(ss, b2)
			if k2 > free * .85 and not _hidden(ss, body_, target + b2 * k2): lift = l2; break
	if lift == 0.0 and free < .97:
		var best := free
		for l2: float in ([.15, .3, .45, .6] if free > .5 or p.mag else [.15, .3, .45, .6, .85, 1.1]):      # a wall right behind: high up, and look down
			var k2 := _clear(ss, back.rotated(view.x, -l2) * dist + side) - l2 * .35
			if k2 > best + .12: best = k2; lift = l2
	_lift = lerpf(_lift, lift, 1.0 - exp(-7.0 * dt)); if _lift > .002: back = back.rotated(view.x, -_lift)
	var safe: float = _clear(ss, back * dist + side)
	# still no room: drift round to a side that has some, unless the player is turning the camera or going fast
	if safe * dist < 2.6 and idle > .5 and sp < 7.0 and not p.mag:
		round_in -= dt
		if round_in < 0.0:
			round_in = .15; var room := safe + .15; round_to = 0.0
			for a: float in [.4, -.4, .8, -.8, 1.2, -1.2]:
				var k3 := _clear(ss, (back * dist + side).rotated(frame.y, a)) - absf(a) * .08
				if k3 > room: room = k3; round_to = signf(a)
		yaw += round_to * 1.5 * dt * auto
	else: round_to = 0.0; round_in = 0.0
	_near = lerpf(_near, safe, 1.0 - exp(-4.0 * dt)) if safe > _near else maxf(safe, _near - 7.0 * dt)      # in within a tenth of a second or so: at once is a jolt
	shake = maxf(0.0, shake - dt * .9); kick = maxf(0.0, kick - dt * 2.4)
	var s := shake * shake * 6.0 * shake_scale
	var off := (view.x * sin(clock * 47.0) + view.y * sin(clock * 59.0 + 1.0)) * s * .22
	var look := Basis(view.x, -maxf(0.0, _lift - .3) * 1.05) * view      # from high up it looks down at Burr
	cam.global_transform = Transform3D(look * Basis(Vector3.FORWARD, p.steer_lean * -.05 * (1.0 if p.wheel else 0.0) + sin(clock * 41.0) * s * .03), target + (back * dist + side) * _near + off)
	if Game.main and Game.main.burr: Game.main.burr.show_by(smoothstep(.9, 2.0, dist * _near))      # against a wall: look past Burr, not at its tyre
	dip_v += (-dip * 130.0 - dip_v * 15.0) * minf(dt, .03); dip = clampf(dip + dip_v * minf(dt, .03), -.4, .2)      # it goes down with a landing, and comes back
	if absf(dip) > .004 and shake_scale > 0.0:
		var a := cam.global_position; var b := a + frame.y * dip * shake_scale
		if ss.intersect_ray(PhysicsRayQueryParameters3D.create(a, b + (b - a).normalized() * .2, 1, [p.get_rid()])).is_empty(): cam.global_position = b
	var gf := Game.world.height(cam.global_position.x, cam.global_position.z) + .35
	if cam.global_position.y < gf: cam.global_position.y = gf
	cam.fov = lerpf(cam.fov, fov + (clampf(sp - 9.0, 0, 30) * .62 + kick * 7.0) * rush, 1.0 - exp(-6.0 * dt))
var dip := 0.0
var dip_v := 0.0
var _near := 1.0
var _lift := 0.0
var round_to := 0.0
var round_in := 0.0
func _clear(ss: PhysicsDirectSpaceState3D, way: Vector3) -> float:
	q2.motion = way; var h := ss.cast_motion(q2); return h[0] if h.size() else 1.0
func _hidden(ss: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool: q3.from = a; q3.to = b; return not ss.intersect_ray(q3).is_empty()
var q3 := PhysicsRayQueryParameters3D.new()
var q2 := PhysicsShapeQueryParameters3D.new()

func rumble_from(at: Vector3, power: float) -> void:
	var d := cam.global_position.distance_to(at); var k := power / (1.0 + d * d * .0012)
	shake = minf(.75, maxf(shake, k)); ctl.rumble(k * .5, k, .22)
