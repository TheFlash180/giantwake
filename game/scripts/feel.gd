class_name Feel
extends Node
## What the wheel rolls on, felt in the controller: a light hum, different for each kind of ground. And the edge of a magnet road:
## a hard shake, sparks and a scrape on that side, before the wheel is off it.
const NEAR := [1.25, .8, .4]      # how close an edge is to the middle of the wheel, and how loud it says so: a road is some 4.6 m wide
const LOUD := [.35, .65, 1.0]
const EVERY := .05
var p: Player
var ctl: Controls
var edge := 0.0                 # 0 safe .. 1 half off; burr_sound.gd scrapes by it
var side := 0.0                 # where that edge is: 1 right, -1 left
var now := Vector2.ZERO         # what is felt: the quick motor, the heavy one
var due := 0.0
var spark := 0.0

func _init(player: Player, controls: Controls) -> void: p = player; ctl = controls; p.landed.connect(_down)

## coming down: a tap for a hop, a thump for a long fall
func _down(v: float) -> void: if v > 4.0: ctl.rumble(clampf(v / 45.0, .08, .5), clampf((v - 2.0) / 26.0, .08, 1.0), .07 + clampf(v / 200.0, 0, .15))

func _physics_process(dt: float) -> void:
	due -= dt; spark -= dt; if due > 0.0: return
	due = EVERY; var v := p.vel.length(); var on := p.wheel and p.grounded and not p.frozen and v > 1.5; _look(on and p.mag and v > 4.0)
	var k := clampf(v / 26.0, 0, 1.2); now = Vector2.ZERO
	if on:
		if p.mag: now = Vector2(.05 + .07 * k, 0)
		elif p.skimming: now = Vector2(.06, .05 + .05 * k)
		elif p.ride: now = Vector2(.05 + .13 * k, .02)
		else: now = Vector2(.02, .04 + .13 * k * randf_range(.4, 1.0))      # earth is uneven
		now.y += p.brake * .16 * clampf(v / 14.0, 0, 1)
		if edge > 0.0: now = Vector2(.12 + .15 * edge, .15 + .55 * edge)
	if now != Vector2.ZERO: ctl.hum(now.x, now.y, EVERY * 1.6)
	if edge > 0.0 and spark <= 0.0: spark = .1; Fx.burst("sparks", p.global_position - p.up * .5 + _right() * side * .35, p.up * .6 + _right() * side - p.vel.normalized(), .4)

func _right() -> Vector3: return p.vel.normalized().cross(p.up).normalized()

func _look(on: bool) -> void:
	edge = 0.0; if not on: return
	var r := _right(); var o := p.global_position; if r.length() < .5: return
	for s: float in [1.0, -1.0]:
		if _road(o + r * s * NEAR[0]): continue
		if edge > 0.0: edge = 0.0; return      # none on either side: a narrow ledge or a tight bend, no side to steer to
		edge = LOUD[0]; side = s
		for i in [1, 2]: if not _road(o + r * s * NEAR[i]): edge = LOUD[i]

func _road(o: Vector3) -> bool: return not p._ray(o + p.up * .5, o - p.up * 1.4, Player.L_MAG).is_empty()
