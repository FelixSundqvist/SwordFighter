extends SceneTree
## Shared set-up for the headless checks. Each tests/test_*.gd extends this; see tools/check.sh.

const STEP: float = 1.0 / 60.0

var _failures: int = 0
var _duel: Node
var _a: Fighter
var _b: Fighter


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAILED: " + what)


## Bodies are pushed apart closer than about 1.6 m.
func _fresh() -> void:
	_duel.call("restart")
	_a.position = Vector3(0.0, 0.0, 0.7)
	_b.position = Vector3(0.0, 0.0, -0.7)


## Outside a physics frame a fighter moves less than its velocity says: measure velocity, or await
## physics_frame before measuring distance.
func _tick(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_a.tick(STEP)
		_b.tick(STEP)


func _guard(who: Fighter) -> void:
	who.press(&"block")
	who.block_held = true


## Puts `who` into the active part of a swing.
func _swing(who: Fighter, heavy: bool = false) -> void:
	who.press(&"heavy" if heavy else &"light")
	_tick(STEP)
	# One extra frame: summed frame times can fall just short of the wind-up.
	_tick(who.attack.windup() + STEP)


## Puts `who` into the landing of a leaping attack.
func _leap(who: Fighter) -> void:
	who.press(&"jump")
	_tick(STEP)
	who.press(&"light")
	_tick(STEP)
	_tick(who.attack.windup() + STEP)


func _run() -> void:
	_duel = (load("res://duel/duel.tscn") as PackedScene).instantiate()
	root.add_child(_duel)
	_duel.set_physics_process(false)
	_a = _duel.get_node("Player")
	_b = _duel.get_node("Enemy")
	await _tests()

	_duel.free()
	if _failures == 0:
		print("tests ok")
	quit(1 if _failures > 0 else 0)


## Overridden by each suite.
func _tests() -> void:
	push_error("FAILED: a suite has no tests")


func _frames(seconds: float) -> void:
	for i: int in ceili(seconds / STEP) + 1:
		_duel.call("_physics_process", STEP)
