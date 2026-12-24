class_name DodgeState
extends FighterState

var time: float = 0.0
var direction: Vector3 = Vector3.ZERO
var distance: float = 0.0


func enter() -> void:
	time = 0.0
	distance = fighter.loadout.dodge_distance
	# No direction held: step backwards.
	direction = (
		fighter.move_dir.normalized() if fighter.move_dir.length() > 0.1 else fighter.global_basis.z
	)
	fighter.dodge_ready_at = fighter.clock + fighter.loadout.dodge_cooldown


func tick(delta: float) -> void:
	var before: float = travelled()
	time += delta
	fighter.velocity = direction * distance * (travelled() - before) / delta
	# The end of a dodge flows into a jump or a quick cut.
	var cut: bool = fighter.buffered == &"light"
	if not invulnerable() and (fighter.try_jump() or (cut and fighter.try_attack())):
		return
	if time >= fighter.loadout.dodge_time:
		fighter.change(fighter.idle)


## Share of the dodge distance covered so far, 0 to 1.
func travelled() -> float:
	var p: float = clampf(time / fighter.loadout.dodge_time, 0.0, 1.0)
	return 1.0 - pow(1.0 - pow(p, fighter.loadout.dodge_buildup), fighter.loadout.dodge_snap)


func invulnerable() -> bool:
	return time < fighter.loadout.dodge_iframes


func info() -> String:
	return "invulnerable" if invulnerable() else "exposed"
