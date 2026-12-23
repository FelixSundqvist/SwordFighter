class_name AiController
extends RefCounted
## Simple opponent: closes in, attacks, and reacts to swings after a delay.

## RIPOSTE never attacks first: it parries every swing it can and always counters.
enum Mode { NORMAL, IDLE, ATTACK_ONLY, BLOCK_ONLY, RIPOSTE }

var mode: Mode = Mode.NORMAL
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _wait: float = 0.0
var _seen_for: float = 0.0
var _exposed_for: float = 0.0
var _decided: bool = false
var _defence: StringName = &""
var _parrying: bool = false
var _answering_chain: bool = false
var _chain_rolled: bool = false
var _riposte_rolled: bool = false
var _countering: bool = false


func _init(seed_value: int) -> void:
	rng.seed = seed_value


func drive(me: Fighter, foe: Fighter, delta: float) -> void:
	me.move_dir = Vector3.ZERO
	me.block_held = mode == Mode.BLOCK_ONLY
	if me.state == me.attack or me.state == me.stagger or me.clock < delta * 2.0:
		_wait = me.tuning.ai_wait
	_wait -= delta
	if mode == Mode.IDLE or mode == Mode.BLOCK_ONLY or me.state == me.dead or foe.state == foe.dead:
		return
	_consider_chain(me)
	_consider_riposte(me)
	var to: Vector3 = foe.position - me.position
	var in_range: bool = to.length() <= me.loadout.reach
	# A staggered or exhausted opponent cannot answer: press the advantage.
	var exposed: bool = foe.state == foe.stagger or foe.state == foe.exhausted
	_exposed_for = _exposed_for + delta if exposed else 0.0
	if mode == Mode.NORMAL and _exposed_for >= me.tuning.ai_reaction and me.stamina > 0.0:
		_punish(me, foe, to)
		return
	if (mode == Mode.NORMAL or mode == Mode.RIPOSTE) and _defend(me, foe, delta):
		return
	# Back off to recover when nearly out of stamina.
	if mode == Mode.NORMAL and me.stamina < me.loadout.light_cost:
		me.move_dir = -to.normalized()
	elif not in_range:
		me.move_dir = to.normalized()
	elif mode == Mode.RIPOSTE:
		return
	elif (
		not (me.riposte_left > 0.0 and _countering)
		and _wait <= 0.0
		and rng.randf() < me.tuning.ai_attack_rate * delta
	):
		# A light press while a riposte is ready would counter after all, so only heavies then.
		var heavy: bool = me.riposte_left > 0.0 or rng.randf() < me.tuning.ai_heavy_share
		me.press(&"heavy" if heavy else &"light")


## Decides once per landed swing whether to follow it up.
func _consider_chain(me: Fighter) -> void:
	if me.state != me.attack:
		_chain_rolled = false
	elif me.attack.landed and not _chain_rolled:
		_chain_rolled = true
		if rng.randf() < me.tuning.ai_chain_share:
			me.press(&"light")


## Decides once per parry whether to counter at once.
func _consider_riposte(me: Fighter) -> void:
	if me.riposte_left <= 0.0:
		_riposte_rolled = false
	elif not _riposte_rolled:
		_riposte_rolled = true
		_countering = mode == Mode.RIPOSTE or rng.randf() < me.tuning.ai_riposte_share
		if _countering:
			me.press(&"light")


## No waiting and no retreating; a heavy swing if the opening lasts long enough for one.
func _punish(me: Fighter, foe: Fighter, to: Vector3) -> void:
	if to.length() > me.loadout.reach:
		me.move_dir = to.normalized()
		return
	if me.state == me.attack:
		return
	var opening: float = foe.stagger.left if foe.state == foe.stagger else foe.exhaustion
	# A light press here would be the counter it just passed on.
	var declined: bool = me.riposte_left > 0.0 and not _countering
	me.press(&"heavy" if declined or opening >= me.loadout.heavy_windup else &"light")


## Returns true while the AI is busy answering the opponent's swing.
func _defend(me: Fighter, foe: Fighter, delta: float) -> bool:
	# The opponent's swing lands further out than its reach, by our own radius.
	var threatened: bool = (
		me.position.distance_to(foe.position) <= foe.loadout.reach + Fighter.RADIUS
	)
	if (
		foe.state != foe.attack
		or foe.attack.phase() == AttackState.Phase.RECOVERY
		or not threatened
	):
		_seen_for = 0.0
		_decided = false
		return false
	# The second swing of a chain is a new threat to answer.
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
				if me.stamina > 0.0 and me.clock >= me.dodge_ready_at:
					me.press(&"dodge")
				else:
					_defence = &"block"
	if mode == Mode.RIPOSTE:
		_defence = &"block"
		_parrying = true
	# A parry waits for the last moment; a plain block goes up at once.
	var due: bool = (
		foe.attack.windup() - foe.attack.time <= me.loadout.parry_window * me.tuning.ai_parry_timing
	)
	me.block_held = _defence == &"block" and (due or not _parrying)
	if me.block_held and _parrying and me.state != me.block:
		me.press(&"block")
	return _defence != &""
