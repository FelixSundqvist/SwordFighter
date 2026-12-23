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
## True on the attack out of a jump: a dive forward that only pays off against an open opponent.
var leap: bool = false
## The leap caught its target open.
var opened: bool = false
## How high the jump was when the leap started.
var leap_from: float = 0.0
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
	leap = false
	opened = false
	_queued = false


func windup() -> float:
	if chained:
		return fighter.loadout.chain_windup
	if riposte:
		return fighter.loadout.riposte_windup
	if leap:
		return fighter.loadout.leap_windup
	return fighter.loadout.heavy_windup if heavy else fighter.loadout.light_windup


func active() -> float:
	if leap:
		return fighter.loadout.leap_active
	return fighter.loadout.heavy_active if heavy else fighter.loadout.light_active


func recovery() -> float:
	var base: float = fighter.loadout.heavy_recovery if heavy else fighter.loadout.light_recovery
	if leap:
		base = fighter.loadout.leap_clean_recovery if landed else fighter.loadout.leap_recovery
	return base + extra_recovery


func phase() -> Phase:
	if time < windup():
		return Phase.WINDUP
	return Phase.ACTIVE if time < windup() + active() else Phase.RECOVERY


func can_cancel() -> bool:
	return not leap and time < windup() * fighter.loadout.cancel_fraction


func left() -> float:
	return windup() + active() + recovery() - time


## Ground the leap has yet to cover.
func leap_left() -> float:
	return fighter.loadout.leap_distance * maxf(0.0, 1.0 - time / windup()) if leap else 0.0


## How far a leap has come out of its dive after landing, 0 to 1.
func settled() -> float:
	return smoothstep(0.0, fighter.loadout.follow_time, time - windup()) if leap else 0.0


## How low a landed leap crouches, 0 to 1. Stands up again at the end.
func crouch() -> float:
	return settled() * smoothstep(0.0, 0.2, left())


func height() -> float:
	if not leap:
		return 0.0
	var p: float = clampf(time / windup(), 0.0, 1.0)
	return leap_from * (1.0 - p) + fighter.tuning.jump_height * 2.0 * p * (1.0 - p)


func tick(delta: float) -> void:
	var to_go: float = leap_left()
	time += delta
	fighter.velocity = -fighter.global_basis.z * (to_go - leap_left()) / delta
	# A leap flies where it was aimed, so a sidestep beats it.
	if phase() == Phase.WINDUP and not leap:
		fighter.turn(delta)
	if _turns_into_leap():
		return
	if can_cancel():
		if fighter.try_dodge():
			return
		if fighter.buffered == &"block" and fighter.exhaustion <= 0.0:
			fighter.change(fighter.block)
			return
	# A second light press at any point of the swing is remembered.
	# After a miss the press stays buffered, to start a new swing from idle.
	var open: bool = landed or phase() != Phase.RECOVERY
	if open and not heavy and not chained and not leap and fighter.buffered == &"light":
		_queued = true
		fighter.consume()
	if phase() == Phase.RECOVERY:
		# Only a swing that got through flows on; a miss or a block stays punishable.
		if _queued and landed and fighter.stamina > 0.0:
			_chain()
			return
		if not has_hit and not _whiff_applied:
			_whiff_applied = true
			fighter.show_event("MISSED", Color.LIGHT_GRAY)
			var weapon: Loadout = fighter.loadout
			extra_recovery += weapon.leap_whiff_recovery if leap else weapon.whiff_recovery
		if left() <= 0.0:
			fighter.change(fighter.idle)


## The attack button came just before the jump button: take the swing back and leap.
func _turns_into_leap() -> bool:
	if leap or chained or riposte or time > fighter.tuning.leap_press_gap:
		return false
	if fighter.buffered != &"jump" or fighter.stamina <= 0.0:
		return false
	fighter.stamina += fighter.loadout.heavy_cost if heavy else fighter.loadout.light_cost
	fighter.press(&"light")
	return fighter.try_jump()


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
	if leap:
		return "leap"
	return "riposte" if riposte else "light"


func info() -> String:
	var ends: Array[float] = [windup(), windup() + active(), windup() + active() + recovery()]
	return "%s %s %.2fs" % [_kind(), Phase.keys()[phase()], ends[phase()] - time]
