class_name AttackState
extends FighterState

enum Phase { WINDUP, ACTIVE, RECOVERY }

var heavy: bool = false
var time: float = 0.0
var has_hit: bool = false
var extra_recovery: float = 0.0
var _whiff_applied: bool = false


func enter() -> void:
	time = 0.0
	has_hit = false
	extra_recovery = 0.0
	_whiff_applied = false


func windup() -> float:
	return fighter.loadout.heavy_windup if heavy else fighter.loadout.light_windup


func active() -> float:
	return fighter.loadout.heavy_active if heavy else fighter.loadout.light_active


func recovery() -> float:
	var base: float = fighter.loadout.heavy_recovery if heavy else fighter.loadout.light_recovery
	return base + extra_recovery


func phase() -> Phase:
	if time < windup():
		return Phase.WINDUP
	return Phase.ACTIVE if time < windup() + active() else Phase.RECOVERY


func can_cancel() -> bool:
	return time < windup() * fighter.loadout.cancel_fraction


func tick(delta: float) -> void:
	time += delta
	fighter.velocity = Vector3.ZERO
	if phase() == Phase.WINDUP:
		fighter.turn(delta)
	if can_cancel():
		if fighter.try_dodge():
			return
		if fighter.buffered == &"block" and fighter.exhaustion <= 0.0:
			fighter.change(fighter.block)
			return
	if phase() == Phase.RECOVERY:
		if not has_hit and not _whiff_applied:
			_whiff_applied = true
			extra_recovery += fighter.loadout.whiff_recovery
		if time >= windup() + active() + recovery():
			fighter.change(fighter.idle)


func info() -> String:
	var ends: Array[float] = [windup(), windup() + active(), windup() + active() + recovery()]
	return (
		"%s %s %.2fs" % ["heavy" if heavy else "light", Phase.keys()[phase()], ends[phase()] - time]
	)
