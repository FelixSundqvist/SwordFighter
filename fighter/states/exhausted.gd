class_name ExhaustedState
extends FighterState
## Out of stamina: no moving, attacking, blocking or dodging until the time is served.


func tick(delta: float) -> void:
	fighter.velocity = Vector3.ZERO
	fighter.exhaustion -= delta
	if fighter.exhaustion <= 0.0:
		fighter.change(fighter.idle)


func info() -> String:
	return "%.2fs" % fighter.exhaustion
