class_name AiController
extends RefCounted
## Simple opponent: closes in, attacks, and reacts to swings after a delay.

## RIPOSTE never attacks first: it parries every swing it can and always counters.
## EXHAUSTED and GUARD_BROKEN hold it helpless until hit; CHAIN and HEAVY_ONLY only throw that.
## AVOIDANT never attacks: it keeps away, and dodges a swing that gets close.
## LEAP only leaps, backing off to get the distance.
enum Mode {
	NORMAL,
	IDLE,
	ATTACK_ONLY,
	BLOCK_ONLY,
	RIPOSTE,
	EXHAUSTED,
	GUARD_BROKEN,
	CHAIN,
	HEAVY_ONLY,
	AVOIDANT,
	LEAP,
}

var mode: Mode = Mode.NORMAL
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Share of its recent blows that were parried.
var parried_share: float = 0.0
var _wait: float = 0.0
## Seconds on its feet before a practice mode puts it down again.
var _gap: float = 0.0
## How long it means to hold the heavy it is swinging.
var _charge_for: float = 0.0
## Which way round the arena it is fleeing, 1 or -1.
var _flee_side: float = 1.0
var _seen_for: float = 0.0
var _exposed_for: float = 0.0
var _decided: bool = false
var _defence: StringName = &""
var _parrying: bool = false
var _answering_chain: int = 0
var _chain_rolled: bool = false
var _riposte_rolled: bool = false
var _countering: bool = false
## Seconds until the riposte it settled on; below 0 when there is none.
var _counter_in: float = -1.0
var _foe_parried: bool = false
var _chase: float = 0.0
## Seconds until it tries to dodge out of a parry; below 0 until it has decided.
var _escape_in: float = -1.0
var _was_parried: bool = false
var _was_connected: bool = false


func _init(seed_value: int) -> void:
	rng.seed = seed_value


func drive(me: Fighter, foe: Fighter, delta: float) -> void:
	me.move_dir = Vector3.ZERO
	me.block_held = mode == Mode.BLOCK_ONLY
	if me.state != me.attack or me.attack.time > me.attack.swing_start():
		_charge_for = 0.0
	me.heavy_held = me.attack.charge < _charge_for
	if me.state == me.attack or me.state == me.stagger or me.clock < delta * 2.0:
		_wait = me.tuning.ai_wait
	if me.clock < delta * 2.0:
		_chase = 0.0
	_wait -= delta
	_watch_parries(me)
	if mode == Mode.IDLE or mode == Mode.BLOCK_ONLY or me.state == me.dead or foe.state == foe.dead:
		return
	if mode in [Mode.EXHAUSTED, Mode.GUARD_BROKEN, Mode.AVOIDANT]:
		_practise(me, foe, delta)
		return
	_consider_chain(me)
	var to: Vector3 = foe.position - me.position
	if me.state == me.stagger and me.stagger.escapable:
		# Still reads the counter, to have its guard up in time for a late one.
		if mode == Mode.NORMAL or mode == Mode.RIPOSTE:
			_defend(me, foe, delta)
		_consider_escape(me, delta)
		return
	_escape_in = -1.0
	if _consider_riposte(me, to, delta) or _consider_leap(me, foe, to, delta):
		return
	_consider_chase(me, foe, delta)
	var in_range: bool = to.length() <= me.loadout.reach
	# An opponent that cannot answer: press the advantage.
	_exposed_for = _exposed_for + delta if _opening(foe) > 0.0 else 0.0
	if mode == Mode.NORMAL and _exposed_for >= me.tuning.ai_reaction and me.stamina > 0.0:
		_punish(me, foe, to)
		return
	if (mode == Mode.NORMAL or mode == Mode.RIPOSTE) and _defend(me, foe, delta):
		return
	var noticed: bool = _chase <= me.tuning.ai_chase_time - me.tuning.ai_reaction
	if _chase > 0.0 and noticed and me.stamina >= me.loadout.light_cost:
		_press_on(me, to)
	# Back off to recover when nearly out of stamina.
	elif mode == Mode.NORMAL and me.stamina < me.loadout.light_cost:
		me.move_dir = -to.normalized()
	elif not in_range:
		me.move_dir = to.normalized()
	elif (
		mode != Mode.RIPOSTE
		and not (me.riposte_left > 0.0 and _countering)
		and _wait <= 0.0
		and rng.randf() < me.tuning.ai_attack_rate * delta
	):
		# A light press while a riposte is ready would counter after all, so only heavies then.
		var t: Tuning = me.tuning
		# Only the normal opponent adapts, so the practice modes stay the same every time.
		var wary: float = 0.0
		if mode == Mode.NORMAL:
			wary = clampf(parried_share / maxf(0.01, t.ai_adapt_full), 0.0, 1.0)
		var heavies: float = lerpf(t.ai_heavy_share, t.ai_adapt_heavy_share, wary)
		var heavy: bool = me.riposte_left > 0.0 or rng.randf() < heavies
		if mode == Mode.CHAIN or mode == Mode.HEAVY_ONLY:
			heavy = mode == Mode.HEAVY_ONLY
		me.press(&"heavy" if heavy else &"light")
		var held: float = lerpf(t.ai_charge_share, t.ai_adapt_charge_share, wary)
		if heavy and rng.randf() < held:
			_charge_for = rng.randf() * me.loadout.charge_max_time


## Keeps a running share of its blows that were parried; hits and blocks count against it.
func _watch_parries(me: Fighter) -> void:
	var parried: bool = me.state == me.stagger and me.stagger.escapable
	var connected: bool = me.state == me.attack and me.attack.has_hit
	if (parried and not _was_parried) or (connected and not _was_connected):
		var weight: float = 1.0 / maxf(1.0, me.tuning.ai_adapt_memory)
		parried_share = lerpf(parried_share, 1.0 if parried else 0.0, weight)
	_was_parried = parried
	_was_connected = connected


## The modes that do one thing and nothing else.
func _practise(me: Fighter, foe: Fighter, delta: float) -> void:
	if mode == Mode.AVOIDANT:
		_flee(me, foe, delta)
	else:
		_hold_helpless(me, delta)


## Straight away from the other; near the wall, round it on the freer side.
func _flee(me: Fighter, foe: Fighter, delta: float) -> void:
	var away: Vector3 = (me.position - foe.position) * Vector3(1.0, 0.0, 1.0)
	away = away.normalized()
	me.move_dir = away
	var out: Vector3 = me.position * Vector3(1.0, 0.0, 1.0)
	if out.length() > me.tuning.ai_flee_wall:
		var along: Vector3 = out.normalized().rotated(Vector3.UP, PI / 2.0)
		# Keeps its side unless clearly wrong, or it would dither when pinned.
		if along.dot(away) * _flee_side < -0.3:
			_flee_side = -_flee_side
		me.move_dir = (along * _flee_side - out.normalized() * 0.3).normalized()
	var close: bool = me.position.distance_to(foe.position) <= foe.loadout.reach + Fighter.RADIUS
	# One chance per swing, once it has had time to see it.
	var seen: float = me.tuning.ai_reaction
	var just_seen: bool = (
		foe.state == foe.attack and foe.attack.time >= seen and foe.attack.time - delta < seen
	)
	if close and just_seen and rng.randf() < me.tuning.ai_defend_chance:
		me.press(&"dodge")


## Practice only, so it sets the state itself instead of sending commands.
func _hold_helpless(me: Fighter, delta: float) -> void:
	var t: Tuning = me.tuning
	var down: bool = me.state == me.exhausted or (me.state == me.stagger and me.stagger.long)
	if down:
		_gap = t.ai_practice_gap
		if me.state == me.exhausted:
			me.exhaustion = t.exhausted_time
		else:
			me.stagger.left = t.guard_break_stagger
		return
	if me.state != me.idle:
		return
	_gap -= delta
	if _gap > 0.0:
		return
	if mode == Mode.EXHAUSTED:
		me.stamina = 0.0
		me.exhaustion = t.exhausted_time
		me.change(me.exhausted)
	else:
		me.stun(t.guard_break_stagger)


## Decides once per landed swing whether to follow it up.
func _consider_chain(me: Fighter) -> void:
	if me.state != me.attack or not me.attack.landed:
		_chain_rolled = false
	elif not _chain_rolled:
		_chain_rolled = true
		if rng.randf() < me.tuning.ai_chain_share or mode == Mode.CHAIN:
			me.press(&"light")


## Decides once per parry whether and when to counter. Returns true while holding the counter back.
func _consider_riposte(me: Fighter, to: Vector3, delta: float) -> bool:
	if me.riposte_left <= 0.0:
		_riposte_rolled = false
		_counter_in = -1.0
		return false
	if not _riposte_rolled:
		_riposte_rolled = true
		_foe_parried = true
		_countering = mode == Mode.RIPOSTE or rng.randf() < me.tuning.ai_riposte_share
		if _countering:
			var held: bool = rng.randf() < me.tuning.ai_riposte_delay_share
			_counter_in = me.tuning.ai_riposte_delay if held else 0.0
	if _counter_in < 0.0:
		return false
	if _counter_in == 0.0:
		_counter_in = -1.0
		me.press(&"light")
		return false
	_counter_in = maxf(0.0, _counter_in - delta)
	# Steps in while it holds the counter, so dodging early does not carry the other out of reach.
	if to.length() > me.loadout.attack_step_stop:
		me.move_dir = to.normalized()
	return true


## Starts pressing on when the other dodges out of its parry.
func _consider_chase(me: Fighter, foe: Fighter, delta: float) -> void:
	# Its own swing uses up the time to react, not the time to chase.
	if me.state != me.attack or _chase > me.tuning.ai_chase_time - me.tuning.ai_reaction:
		_chase -= delta
	if not _foe_parried:
		return
	if foe.state == foe.dodge:
		_foe_parried = false
		_chase = me.tuning.ai_chase_time
	elif foe.state != foe.stagger or not foe.stagger.escapable:
		_foe_parried = false


## Closes in and swings at once, without the usual wait.
func _press_on(me: Fighter, to: Vector3) -> void:
	if to.length() > me.loadout.reach:
		me.move_dir = to.normalized()
	elif me.state != me.attack:
		_chase = 0.0
		# A light press would be the counter it passed on.
		me.press(&"heavy" if me.riposte_left > 0.0 and not _countering else &"light")


## Decides once per time it is parried whether and when to dodge out.
func _consider_escape(me: Fighter, delta: float) -> void:
	if _escape_in < 0.0:
		var t: Tuning = me.tuning
		var tries: bool = mode == Mode.NORMAL and rng.randf() < t.ai_escape_share
		_escape_in = (
			me.loadout.parried_dodge_delay + rng.randf() * t.ai_escape_spread if tries else INF
		)
	_escape_in = maxf(0.0, _escape_in - delta)
	if _escape_in == 0.0:
		me.press(&"dodge")


## Seconds the other cannot answer for.
func _opening(foe: Fighter) -> float:
	if foe.state == foe.stagger:
		return foe.stagger.left
	if foe.state == foe.jump:
		return foe.jump.left()
	if foe.state == foe.attack and foe.attack.leap:
		return foe.attack.left() if foe.attack.phase() == AttackState.Phase.RECOVERY else 0.0
	return foe.exhaustion if foe.state == foe.exhausted else 0.0


## No waiting and no retreating; a heavy swing if the opening lasts long enough for one.
func _punish(me: Fighter, foe: Fighter, to: Vector3) -> void:
	if to.length() > me.loadout.reach:
		me.move_dir = to.normalized()
		return
	# A jump is closed in on but never swung at: the blow could come too late, or meet a leap.
	if me.state == me.attack or foe.state == foe.jump:
		return
	# A light press here would be the counter it just passed on.
	var declined: bool = me.riposte_left > 0.0 and not _countering
	me.press(&"heavy" if declined or _opening(foe) >= me.loadout.heavy_windup else &"light")


## Leaps from outside arm's length, at once at times when the other cannot answer. The LEAP mode
## does nothing else, so it also moves here and keeps the rest of drive() out of it.
func _consider_leap(me: Fighter, foe: Fighter, to: Vector3, delta: float) -> bool:
	if mode != Mode.NORMAL and mode != Mode.LEAP:
		return false
	var far: float = me.loadout.reach + me.loadout.leap_distance - me.tuning.ai_leap_spare
	var practising: bool = mode == Mode.LEAP
	if practising and me.state != me.attack and me.state != me.jump:
		if to.length() <= me.loadout.reach:
			me.move_dir = -to.normalized()
		elif to.length() > far:
			me.move_dir = to.normalized()
	# Never at a jump it has seen, nor into a swing that is still coming.
	var swinging: bool = (
		foe.state == foe.attack and foe.attack.phase() != AttackState.Phase.RECOVERY
	)
	var fits: bool = (
		(me.state == me.idle or me.state == me.block)
		and to.length() > me.loadout.reach
		and to.length() <= far
		and foe.state != foe.jump
		and (practising or not swinging)
		and me.riposte_left <= 0.0
		and me.stamina >= me.loadout.jump_cost + me.loadout.leap_cost
	)
	var opening: bool = _opening(foe) > 0.0 and _exposed_for >= me.tuning.ai_reaction
	if fits and (_wait <= 0.0 or opening):
		if practising or rng.randf() < me.tuning.ai_leap_rate * delta:
			me.press(&"jump")
			me.press(&"light")
			return true
	return practising


## Returns true while the AI is busy answering the opponent's swing.
func _defend(me: Fighter, foe: Fighter, delta: float) -> bool:
	# The opponent's swing lands further out than its reach, by our own radius.
	var threatened: bool = (
		me.position.distance_to(foe.position)
		<= (
			foe.loadout.reach
			+ Fighter.RADIUS
			+ foe.attack.leap_left()
			+ (0.0 if foe.attack.leap else foe.attack.step_length())
		)
	)
	if (
		foe.state != foe.attack
		or foe.attack.phase() == AttackState.Phase.RECOVERY
		or not threatened
	):
		_seen_for = 0.0
		_decided = false
		return false
	# Each further swing of a chain is a new threat to answer.
	if foe.attack.chained != _answering_chain:
		_answering_chain = foe.attack.chained
		_seen_for = 0.0
		_decided = false
	_seen_for += delta
	if _seen_for < me.tuning.ai_reaction:
		# A guard already up stays up while the next cut is read.
		me.block_held = me.state == me.block
		return me.block_held
	if not _decided:
		_decided = true
		var roll: float = rng.randf()
		_defence = &""
		_parrying = rng.randf() < me.tuning.ai_parry_chance
		if roll < me.tuning.ai_defend_chance and mode != Mode.RIPOSTE:
			_defence = (
				&"dodge"
				if roll < me.tuning.ai_defend_chance * me.tuning.ai_dodge_share
				else &"block"
			)
			if _defence == &"dodge":
				# Dodging out of a parry is decided in _consider_escape.
				if me.can_dodge() and me.state != me.stagger and not foe.attack.charging:
					me.press(&"dodge")
				else:
					_defence = &"block"
	if mode == Mode.RIPOSTE:
		_defence = &"block"
		_parrying = true
	if foe.attack.charging and _defence == &"dodge":
		_defence = &"block"
	# A parry waits for the last moment; a plain block goes up at once.
	var due: bool = (
		foe.attack.windup() - foe.attack.time <= me.loadout.parry_window * me.tuning.ai_parry_timing
	)
	# A full charge breaks a guard, so get out of its way instead unless trying to parry it.
	var breaks: bool = foe.attack.power() >= 1.0 and not _parrying
	if breaks and _defence == &"block" and me.can_dodge() and me.state != me.stagger:
		if due and not foe.attack.charging:
			me.press(&"dodge")
		me.block_held = false
		return true
	me.block_held = _defence == &"block" and (due or not _parrying)
	if me.block_held and _parrying and me.state != me.block:
		me.press(&"block")
	# Never swings into a leap it has seen: that is the opening the leap needs.
	return _defence != &"" or foe.attack.leap
