class_name ExhaustedState
extends FighterState
## Out of stamina: no moving, attacking, blocking or dodging until the time is served.

## Seconds since giving out, which the practice mode cannot reset as it does the time to serve.
var time: float = 0.0


func enter() -> void:
	time = 0.0


func tick(delta: float) -> void:
	time += delta
	fighter.velocity = Vector3.ZERO
	fighter.exhaustion -= delta
	if fighter.exhaustion <= 0.0:
		fighter.change(fighter.idle)


func info() -> String:
	return "%.2fs" % fighter.exhaustion
