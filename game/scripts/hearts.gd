class_name Hearts
extends Node
## What Burr can bear: an enemy's touch takes one heart, a fall takes none. Lamps fill them up, and a beaten enemy gives one back.
## Each Burr has its own, and nothing here asks for "the player": there may be more than one some day.

signal changed(by: int)
signal out                      # the last one went

const SAFE := 1.5               # after a hit nothing can hurt it for this long
var p: Player
var most := 3
var n := 3
var safe := 0.0

func _init(of: Player) -> void: p = of; name = "Hearts"
func _physics_process(dt: float) -> void: safe = maxf(0.0, safe - dt)

## in a run against the clock and on the last road a hit costs time, and that is enough
static func count() -> bool: return Game.set_.hearts and not (Game.main.runs.on >= 0 or Game.main.finale.on)

## hurt by something; true if that cost a heart
func take() -> bool:
	if not count() or safe > 0.0 or n <= 0: return false
	n -= 1; safe = SAFE; changed.emit(-1)
	if n == 0: safe = 9.0; out.emit()
	return true

func give(k := 1) -> void:
	if n <= 0 or n >= most or not count(): return
	n = mini(most, n + k); changed.emit(1)

func fill() -> void:
	if n >= most: return
	n = most; safe = minf(safe, SAFE); changed.emit(1)
