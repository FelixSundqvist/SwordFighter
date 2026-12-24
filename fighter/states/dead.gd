class_name DeadState
extends FighterState
## Thrown back by the final blow. The round is over, so the distance changes nothing.

## Creeps up while the final blow freezes the fight, so the body takes off in one motion.
var time: float = 0.0
var _away: Vector3 = Vector3.ZERO


func enter() -> void:
	time = 0.0
	_away = fighter.position - fighter.opponent.position
	_away.y = 0.0
	_away = _away.normalized()


func tick(delta: float) -> void:
	var before: float = _travelled()
	time += delta
	# Physics moves a whole step, also when `delta` is a slowed one.
	var step: float = fighter.get_physics_process_delta_time()
	fighter.velocity = _away * (_travelled() - before) / step


## How far through the fall: 0 standing, 1 on the ground.
func fallen() -> float:
	return minf(1.0, time / _length())


## Metres flown: fastest at first, and still on landing.
func _travelled() -> float:
	return fighter.tuning.thrown_distance * fallen() * (2.0 - fallen())


func height() -> float:
	return fighter.tuning.thrown_height * sin(PI * fallen())


func _length() -> float:
	return maxf(0.05, fighter.tuning.thrown_time)
