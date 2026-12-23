class_name DeadState
extends FighterState
## Thrown back by the final blow. The round is over, so the distance changes nothing.

## Stays zero while the final blow freezes the fight, so the body flies after it.
var time: float = 0.0
var _away: Vector3 = Vector3.ZERO


func enter() -> void:
	time = 0.0
	_away = fighter.position - fighter.opponent.position
	_away.y = 0.0
	_away = _away.normalized()


func tick(delta: float) -> void:
	time += delta
	# Fastest at first, and still on landing.
	var speed: float = 2.0 * fighter.tuning.thrown_distance / _length()
	fighter.velocity = _away * speed * (1.0 - fallen())


## How far through the fall: 0 standing, 1 on the ground.
func fallen() -> float:
	return minf(1.0, time / _length())


func height() -> float:
	return fighter.tuning.thrown_height * sin(PI * fallen())


func _length() -> float:
	return maxf(0.05, fighter.tuning.thrown_time)
