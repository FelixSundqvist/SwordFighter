class_name IdleState
extends FighterState
## Standing and walking.


func tick(delta: float) -> void:
	fighter.turn(delta)
	fighter.velocity = fighter.move_dir * fighter.loadout.move_speed
	if fighter.try_attack() or fighter.try_dodge() or fighter.try_jump():
		return
	if fighter.block_held and fighter.stamina > 0.0:
		fighter.change(fighter.block)
