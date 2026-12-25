class_name StaggerState
extends FighterState

var left: float = 0.0
## Seconds since the blow. Only drawn: the flinch is stretched over the whole stagger.
var time: float = 0.0
## Only being parried can be dodged out of. Set after the stagger starts.
var escapable: bool = false
## Longer than the flinch of a plain hit: parried or guard broken.
var long: bool = false
## Ground to be knocked across, spent over the stagger. Set after the stagger starts.
var push: Vector3 = Vector3.ZERO


func enter() -> void:
	time = 0.0


func tick(delta: float) -> void:
	time += delta
	# Fastest at first, and still when the stagger ends.
	var share: float = minf(1.0, 2.0 * delta / maxf(delta, left))
	left -= delta
	fighter.velocity = push * share / delta
	push -= push * share
	if escapable and fighter.try_dodge(true):
		return
	if left <= 0.0:
		fighter.change(fighter.idle)


func info() -> String:
	return "%.2fs%s" % [left, " dodge open" if escapable and fighter.can_dodge() else ""]
