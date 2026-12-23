class_name AiController
extends RefCounted
## Simple opponent: closes in, attacks, and reacts to swings after a delay.

enum Mode { NORMAL, IDLE, ATTACK_ONLY, BLOCK_ONLY }

var mode: Mode = Mode.NORMAL
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _wait: float = 0.0
var _seen_for: float = 0.0
var _exposed_for: float = 0.0
var _decided: bool = false
var _defence: StringName = &""
var _parrying: bool = false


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
	var to: Vector3 = foe.position - me.position
	var in_range: bool = to.length() <= me.loadout.reach
	# A staggered or exhausted opponent cannot answer: press the advantage.
	var exposed: bool = foe.state == foe.stagger or foe.state == foe.exhausted
	_exposed_for = _exposed_for + delta if exposed else 0.0
	if mode == Mode.NORMAL and _exposed_for >= me.tuning.ai_reaction and me.stamina > 0.0:
		_punish(me, foe, to)
		return
	if mode == Mode.NORMAL and _defend(me, foe, delta):
		return
	# Back off to recover when nearly out of stamina.
	if mode == Mode.NORMAL and me.stamina < me.loadout.light_cost:
		me.move_dir = -to.normalized()
	elif not in_range:
		me.move_dir = to.normalized()
	elif _wait <= 0.0 and rng.randf() < me.tuning.ai_attack_rate * delta:
		me.press(&"heavy" if rng.randf() < me.tuning.ai_heavy_share else &"light")


## No waiting and no retreating; a heavy swing if the opening lasts long enough for one.
func _punish(me: Fighter, foe: Fighter, to: Vector3) -> void:
	if to.length() > me.loadout.reach:
		me.move_dir = to.normalized()
		return
	var opening: float = foe.stagger.left if foe.state == foe.stagger else foe.exhaustion
	me.press(&"heavy" if opening >= me.loadout.heavy_windup else &"light")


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
	_seen_for += delta
	if _seen_for < me.tuning.ai_reaction:
		return false
	if not _decided:
		_decided = true
		var roll: float = rng.randf()
		_defence = &""
		_parrying = rng.randf() < me.tuning.ai_parry_chance
		if roll < me.tuning.ai_defend_chance:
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
	# A parry waits for the last moment; a plain block goes up at once.
	var due: bool = (
		foe.attack.windup() - foe.attack.time <= me.loadout.parry_window * me.tuning.ai_parry_timing
	)
	me.block_held = _defence == &"block" and (due or not _parrying)
	if me.block_held and _parrying and me.state != me.block:
		me.press(&"block")
	return _defence != &""
