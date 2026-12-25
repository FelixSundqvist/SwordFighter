class_name FighterState
extends RefCounted

var fighter: Fighter


func enter() -> void:
	pass


func exit() -> void:
	pass


func tick(_delta: float) -> void:
	pass


## Walking velocity. Backing away from the opponent is slower, so a runner can be caught.
## Measured from the opponent, not the facing, or the free camera would get round it.
func stride() -> Vector3:
	var velocity: Vector3 = fighter.move_dir * fighter.loadout.move_speed
	if fighter.opponent == null:
		return velocity
	var to: Vector3 = fighter.opponent.position - fighter.position
	var away: float = clampf(-fighter.move_dir.dot(Vector3(to.x, 0.0, to.z).normalized()), 0.0, 1.0)
	return velocity * lerpf(1.0, fighter.tuning.retreat_scale, away)


## True on the one step that takes `time` to `mark`.
static func passed(time: float, mark: float, delta: float) -> bool:
	return time >= mark and time - delta < mark


## Short text for the debug overlay.
func info() -> String:
	return ""
