class_name Recoil
extends RefCounted
## How far a blow knocks the drawn body off balance. The rules do not notice.

## Backwards if positive, forwards if struck from behind.
var degrees: float = 0.0
var _at: float = 0.0
var _time: float = 1.0


## Knocks `fighter` away from its opponent.
func start(fighter: Fighter, amount: float, seconds: float) -> void:
	degrees = amount
	if (fighter.opponent.position - fighter.position).dot(-fighter.basis.z) < 0.0:
		degrees = -degrees
	_at = fighter.clock
	_time = maxf(0.01, seconds)


## The fighter's clock stands still in a freeze, so the body holds there and recovers after it.
func left(clock: float) -> float:
	return degrees * (1.0 - smoothstep(0.0, 1.0, (clock - _at) / _time))
