extends Node
## Robots that play the game. Run: tools/test.sh climb
var p: Player
var m: Node
var fails := 0
func _ready() -> void:
	m = get_parent(); p = Game.player; await get_tree().physics_frame; await run(); print("RESULT ", "FAIL %d" % fails if fails else "ok"); get_tree().quit(1 if fails else 0)
func run() -> void: pass
func check(ok: bool, what: String) -> void:
	print("  ", "ok   " if ok else "FAIL ", what)
	if not ok: fails += 1
func tick() -> void: await get_tree().physics_frame
func secs(t: float) -> void: for i in int(t * 60): await tick()
