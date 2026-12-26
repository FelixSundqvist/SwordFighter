class_name AttackState
extends FighterState

enum Phase { WINDUP, ACTIVE, RECOVERY }

var heavy: bool = false
var time: float = 0.0
var has_hit: bool = false
## The swing got past the guard.
var landed: bool = false
var extra_recovery: float = 0.0
## Place in a light chain: 0 for the first swing. Every other one cuts back the other way.
var chained: int = 0
## True on the counter after a parry. It can be blocked but not parried.
var riposte: bool = false
## True on the attack out of a jump: a dive forward that only pays off against an open opponent.
var leap: bool = false
## True on the quick cut out of a dodge.
var from_dodge: bool = false
## The blow caught its target recovering or exhausted.
var punished: bool = false
## The blow did extra damage for landing in the back.
var from_behind: bool = false
## The blow knocked its target out of a long stagger or exhaustion.
var released: bool = false
## Seconds the heavy strike has been held back.
var charge: float = 0.0
## Being held back right now.
var charging: bool = false
## A counter that was held back.
var held: bool = false
## The swing carried the feet forward.
var stepped: bool = false
## The leap caught its target open.
var opened: bool = false
## How high the jump was when the leap started.
var leap_from: float = 0.0
## Where the blade was when a chain or riposte started, as (angle, lean).
var swing_from: Vector2 = Vector2.ZERO
var _queued: bool = false
## The stamina has been taken: as the strike starts, so a swing cut off before it is free.
var _paid: bool = false
var _whiff_applied: bool = false


func enter() -> void:
	time = 0.0
	has_hit = false
	landed = false
	extra_recovery = 0.0
	_whiff_applied = false
	chained = 0
	from_dodge = false
	punished = false
	from_behind = false
	released = false
	charge = 0.0
	charging = false
	stepped = false
	held = false
	riposte = false
	leap = false
	opened = false
	_queued = false
	_paid = false


func windup() -> float:
	if chained > 0:
		return fighter.loadout.chain_windup
	if riposte:
		return fighter.loadout.riposte_windup
	if leap:
		return fighter.loadout.leap_windup
	if from_dodge:
		return fighter.loadout.dodge_windup
	return fighter.loadout.heavy_windup if heavy else fighter.loadout.light_windup


## Where in the wind-up the blade leaves the drawn-back pose, and where a charged heavy is held.
func swing_start() -> float:
	return maxf(0.01, windup() - fighter.loadout.swing_time)


## How charged the strike is, 0 to 1.
func power() -> float:
	return clampf(charge / maxf(0.01, fighter.loadout.charge_full_time), 0.0, 1.0)


func damage_scale() -> float:
	return lerpf(1.0, fighter.loadout.charge_damage_scale, power())


## Stamina the strike costs.
func cost() -> float:
	if leap:
		return fighter.loadout.leap_cost
	return fighter.loadout.heavy_cost if heavy else fighter.loadout.light_cost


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
	return not leap and charge <= 0.0 and time < windup() * fighter.loadout.cancel_fraction


func left() -> float:
	return windup() + active() + recovery() - time


## How far this swing can step towards the other. A held counter lunges further.
func step_length() -> float:
	return fighter.loadout.riposte_held_step if held else fighter.loadout.attack_step


## Ground the leap has yet to cover.
func leap_left() -> float:
	if not leap:
		return 0.0
	var flown: float = pow(clampf(time / windup(), 0.0, 1.0), maxf(0.1, fighter.loadout.leap_ease))
	return fighter.loadout.leap_distance * (1.0 - flown)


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
	var flat: float = maxf(0.1, fighter.loadout.leap_flatten)
	var rise: float = fighter.loadout.jump_height * 2.0 * p / flat
	return (leap_from + rise) * (1.0 - pow(p, flat))


func tick(delta: float) -> void:
	var to_go: float = leap_left()
	# Only on reaching the hold point with the button still down, so letting go is final.
	charging = (
		heavy
		and not leap
		and fighter.heavy_held
		and charge < fighter.loadout.charge_max_time
		and time <= swing_start()
		and time + delta >= swing_start()
	)
	if charging:
		time = swing_start()
		charge += delta
	else:
		time += delta
	fighter.velocity = -fighter.global_basis.z * (to_go - leap_left()) / delta
	if charging:
		fighter.velocity = stride() * fighter.loadout.charge_move_scale
	if not _paid and time >= windup():
		_paid = true
		fighter.spend(cost())
	if not leap and not charging:
		_step_in(delta)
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
	# After a block the press stays buffered, to start a new swing from idle.
	var flows: bool = landed or not has_hit
	var open: bool = flows or phase() != Phase.RECOVERY
	var room: bool = chained < int(fighter.loadout.chain_length) - 1
	if open and room and not heavy and not leap and fighter.buffered == &"light":
		_queued = true
		fighter.consume()
	if phase() == Phase.RECOVERY:
		# A cut that got through or met nothing flows on; a blocked one stays punishable.
		if _queued and flows and fighter.stamina > 0.0:
			_chain()
			return
		if not has_hit and not _whiff_applied:
			_whiff_applied = true
			fighter.show_event("MISSED", Color.LIGHT_GRAY)
			var weapon: Loadout = fighter.loadout
			extra_recovery += weapon.leap_whiff_recovery if leap else weapon.whiff_recovery
		if left() <= 0.0:
			fighter.change(fighter.idle)


## Forward in the part of the wind-up that can no longer be cancelled.
func _step_in(delta: float) -> void:
	var from: float = windup() * fighter.loadout.cancel_fraction
	if time < from or time >= windup() or fighter.opponent == null:
		return
	var to: Vector3 = fighter.opponent.position - fighter.position
	var room: float = Vector2(to.x, to.z).length() - fighter.loadout.attack_step_stop
	var pace: float = step_length() / maxf(delta, windup() - from)
	stepped = stepped or room > 0.0
	fighter.velocity = -fighter.global_basis.z * clampf(room / delta, 0.0, pace)


## The attack button came just before the jump button: take the swing back and leap.
func _turns_into_leap() -> bool:
	if leap or chained > 0 or riposte or time > fighter.tuning.leap_press_gap:
		return false
	if fighter.buffered != &"jump" or fighter.stamina <= 0.0:
		return false
	fighter.press(&"light")
	return fighter.try_jump()


func _chain() -> void:
	var from: Vector2 = fighter.view.blade_pose()
	var next: int = chained + 1
	fighter.change(fighter.attack)
	chained = next
	swing_from = from


func _kind() -> String:
	if heavy:
		return "heavy"
	if chained > 0:
		return "chain %d" % (chained + 1)
	if leap:
		return "leap"
	if from_dodge:
		return "dodge cut"
	return "riposte" if riposte else "light"


func info() -> String:
	var ends: Array[float] = [windup(), windup() + active(), windup() + active() + recovery()]
	if charging:
		return "heavy charge %.2fs x%.2f" % [charge, damage_scale()]
	return "%s %s %.2fs" % [_kind(), Phase.keys()[phase()], ends[phase()] - time]
