class_name DodgeState
extends FighterState

var time: float = 0.0
var direction: Vector3 = Vector3.ZERO


func enter() -> void:
	time = 0.0
	# No direction held: step backwards.
	direction = fighter.move_dir.normalized() if fighter.move_dir.length() > 0.1 else fighter.global_basis.z
	fighter.dodge_ready_at = fighter.clock + fighter.tuning.dodge_cooldown


func tick(delta: float) -> void:
	time += delta
	fighter.velocity = direction * fighter.tuning.dodge_distance / fighter.tuning.dodge_time
	if time >= fighter.tuning.dodge_time:
		fighter.change(fighter.idle)


func invulnerable() -> bool:
	return time < fighter.tuning.dodge_iframes


func info() -> String:
	return "invulnerable" if invulnerable() else "exposed"
