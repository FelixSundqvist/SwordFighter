class_name StaggerState
extends FighterState

var left: float = 0.0
## Only being parried can be dodged out of. Set after the stagger starts.
var escapable: bool = false


func tick(delta: float) -> void:
	left -= delta
	fighter.velocity = Vector3.ZERO
	if escapable and fighter.try_dodge():
		fighter.dodge.distance = fighter.tuning.parried_dodge_distance
		return
	if left <= 0.0:
		fighter.change(fighter.idle)


func info() -> String:
	return "%.2fs%s" % [left, " dodge open" if escapable and fighter.can_dodge() else ""]
