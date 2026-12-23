class_name BlockState
extends FighterState

var time: float = 0.0
var can_parry: bool = false


func enter() -> void:
	time = 0.0
	# Tapping block repeatedly must not give a permanent parry.
	can_parry = fighter.clock - fighter.block_released_at >= fighter.tuning.parry_rearm


func exit() -> void:
	fighter.block_released_at = fighter.clock


func tick(delta: float) -> void:
	time += delta
	fighter.turn(delta)
	fighter.velocity = (
		fighter.move_dir * fighter.loadout.move_speed * fighter.loadout.block_move_scale
	)
	if fighter.try_attack() or fighter.try_dodge():
		return
	if not fighter.block_held:
		fighter.change(fighter.idle)


func parry_open() -> bool:
	return can_parry and time <= fighter.loadout.parry_window


func info() -> String:
	return "parry window" if parry_open() else "guard"
