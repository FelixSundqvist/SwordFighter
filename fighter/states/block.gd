class_name BlockState
extends FighterState

var time: float = 0.0
var can_parry: bool = false


func enter() -> void:
	time = 0.0
	# Only a fresh press parries: holding through another action or tapping repeatedly does not.
	var pressed: bool = fighter.buffered == &"block"
	can_parry = pressed and fighter.clock - fighter.block_released_at >= fighter.tuning.parry_rearm
	if pressed:
		fighter.consume()


func exit() -> void:
	fighter.block_released_at = fighter.clock


func tick(delta: float) -> void:
	time += delta
	# Standing guard is free; moving with the guard up costs stamina.
	if not fighter.move_dir.is_zero_approx():
		fighter.spend(fighter.tuning.block_stamina_drain * delta)
	if fighter.stamina <= 0.0:
		fighter.change(fighter.idle)
		return
	fighter.turn(delta)
	fighter.velocity = (
		fighter.move_dir * fighter.loadout.move_speed * fighter.loadout.block_move_scale
	)
	if fighter.try_attack() or fighter.try_dodge() or fighter.try_jump():
		return
	if not fighter.block_held:
		fighter.change(fighter.idle)


func parry_open() -> bool:
	return can_parry and time <= fighter.loadout.parry_window


func info() -> String:
	return "parry window" if parry_open() else "guard"
