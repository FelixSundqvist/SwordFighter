class_name StaggerState
extends FighterState

var left: float = 0.0


func tick(delta: float) -> void:
	left -= delta
	fighter.velocity = Vector3.ZERO
	if left <= 0.0:
		fighter.change(fighter.idle)


func info() -> String:
	return "%.2fs" % left
