class_name AttackState
extends FighterState

enum Phase { WINDUP, ACTIVE, RECOVERY }

var heavy: bool = false
var time: float = 0.0
var has_hit: bool = false
## The swing got past the guard.
var landed: bool = false
var extra_recovery: float = 0.0
## True on the second swing of a light chain, which cuts back the other way.
var chained: bool = false
## True on the counter after a parry. It can be blocked but not parried.
var riposte: bool = false
## Where the blade was when a chain or riposte started, as (angle, lean).
var swing_from: Vector2 = Vector2.ZERO
var _queued: bool = false
var _whiff_applied: bool = false


func enter() -> void:
	time = 0.0
	has_hit = false
	landed = false
	extra_recovery = 0.0
	_whiff_applied = false
	chained = false
	riposte = false
	_queued = false


func windup() -> float:
	if chained:
		return fighter.loadout.chain_windup
	if riposte:
		return fighter.loadout.riposte_windup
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
	# A second light press at any point of the swing is remembered.
	# After a miss the press stays buffered, to start a new swing from idle.
	var open: bool = landed or phase() != Phase.RECOVERY
	if open and not heavy and not chained and fighter.buffered == &"light":
		_queued = true
		fighter.consume()
	if phase() == Phase.RECOVERY:
		# Only a swing that got through flows on; a miss or a block stays punishable.
		if _queued and landed and fighter.stamina > 0.0:
			_chain()
			return
		if not has_hit and not _whiff_applied:
			_whiff_applied = true
			extra_recovery += fighter.loadout.whiff_recovery
		if time >= windup() + active() + recovery():
			fighter.change(fighter.idle)


func _chain() -> void:
	var from: Vector2 = fighter.blade_pose()
	fighter.spend(fighter.loadout.light_cost)
	fighter.change(fighter.attack)
	chained = true
	swing_from = from


func _kind() -> String:
	if heavy:
		return "heavy"
	if chained:
		return "chain"
	return "riposte" if riposte else "light"


func info() -> String:
	var ends: Array[float] = [windup(), windup() + active(), windup() + active() + recovery()]
	return "%s %s %.2fs" % [_kind(), Phase.keys()[phase()], ends[phase()] - time]
