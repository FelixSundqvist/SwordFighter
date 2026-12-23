class_name JumpState
extends FighterState
## In the air, then landing. Nothing works here but the leaping attack, early on.

var time: float = 0.0
var _drift: Vector3 = Vector3.ZERO


func enter() -> void:
	time = 0.0
	# No steering in the air.
	_drift = fighter.move_dir * fighter.loadout.move_speed


func tick(delta: float) -> void:
	time += delta
	fighter.turn(delta)
	fighter.velocity = _drift if time < fighter.tuning.jump_time else Vector3.ZERO
	if can_leap() and fighter.try_leap():
		return
	if left() <= 0.0:
		fighter.change(fighter.idle)


func can_leap() -> bool:
	return time <= fighter.tuning.jump_attack_window


func left() -> float:
	return fighter.tuning.jump_time + fighter.tuning.jump_landing - time


func height() -> float:
	var p: float = clampf(time / fighter.tuning.jump_time, 0.0, 1.0)
	return fighter.tuning.jump_height * 4.0 * p * (1.0 - p)


func info() -> String:
	return "%.2fs%s" % [left(), " leap open" if can_leap() else ""]
