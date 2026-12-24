extends "res://tests/duel_test.gd"
## Combat and round rules.


func _tests() -> void:
	var w: Loadout = _a.loadout
	var t: Tuning = _a.tuning
	_fresh()
	_swing(_a)
	_check(_a.can_hit(_b), "active swing reaches an opponent in range")
	_check(_b.receive_hit(_a, false) == &"hit", "unguarded hit")
	_check(_b.health == t.max_health - w.light_damage, "hit damage")
	_check(w.light_block_drain < w.light_cost, "blocking a light hit costs less than attacking")

	_fresh()
	_b.block_held = true
	_tick(w.parry_window + 0.1)
	_swing(_a)
	var stamina: float = _b.stamina
	_check(_b.receive_hit(_a, false) == &"blocked", "late block is not a parry")
	_check(
		is_equal_approx(_b.health, t.max_health - w.light_damage * w.chip_fraction), "chip damage"
	)
	_check(_b.stamina == stamina - w.light_block_drain, "block drains stamina")

	_fresh()
	_swing(_a)
	_guard(_b)
	_tick(STEP * 2.0)
	_check(_b.receive_hit(_a, false) == &"parried", "block just before the hit parries")
	_check(_b.health == t.max_health and _a.state == _a.stagger, "parry staggers the attacker")

	_fresh()
	_guard(_b)
	_tick(STEP)
	_b.block_held = false
	_tick(STEP)
	_guard(_b)
	_tick(STEP)
	_check(not _b.block.parry_open(), "tapping block does not re-arm the parry")

	_fresh()
	_b.block_held = true
	_tick(w.parry_window + 0.1)
	_swing(_a, true)
	_b.stamina = 1.0
	_check(_b.receive_hit(_a, true) == &"guard_break", "no stamina breaks the guard")

	_fresh()
	_a.stamina = 0.0
	_a.press(&"light")
	_tick(STEP)
	_check(_a.state == _a.idle, "no attack without stamina")

	_fresh()
	_a.stamina = 1.0
	_a.press(&"light")
	_tick(STEP)
	_check(_a.state == _a.attack, "the last attack still happens")
	_tick(w.light_windup + w.light_active + w.light_recovery + w.whiff_recovery + STEP * 2.0)
	_check(_a.state == _a.exhausted, "running out of stamina exhausts")
	_a.press(&"dodge")
	_a.block_held = true
	_tick(STEP)
	_check(_a.state == _a.exhausted, "nothing works while exhausted")
	_tick(t.exhausted_time)
	_check(_a.state != _a.exhausted and _a.stamina > 0.0, "exhaustion ends with some stamina back")

	_fresh()
	_b.press(&"dodge")
	_tick(STEP)
	_check(_b.receive_hit(_a, false) == &"dodged", "dodge is invulnerable at the start")
	_tick(t.dodge_time)
	_check(is_equal_approx(_b.dodge.travelled(), 1.0), "dodge curve ends at full distance")
	_b.press(&"dodge")
	_tick(STEP)
	_check(_b.state == _b.idle, "dodge has a cooldown")

	_fresh()
	_a.press(&"heavy")
	_tick(STEP * 2.0)
	_a.press(&"block")
	_a.block_held = true
	_tick(STEP)
	_check(_a.state == _a.block, "early wind-up cancels into block")

	_fresh()
	_a.press(&"heavy")
	_tick(w.heavy_windup * w.cancel_fraction + STEP * 2.0)
	_a.press(&"dodge")
	_tick(STEP)
	_check(_a.state == _a.attack, "late wind-up cannot cancel")

	_fresh()
	_b.position.z = -6.0
	_swing(_a)
	_check(not _a.can_hit(_b), "out of reach")
	_tick(_a.attack.active() + STEP * 2.0)
	_check(_a.attack.extra_recovery == w.whiff_recovery, "a miss adds recovery")

	_fresh()
	for round_number: int in 2:
		_b.health = 1.0
		_swing(_a)
		# Long enough to reach the hit and sit out the hit-stop.
		_frames(STEP + t.final_hit_stop)
		_check((_duel.get("wins") as Array)[0] == round_number + 1, "round win counted")
		_duel.call("_physics_process", t.round_pause)
		if round_number == 0:
			_check(_b.state == _b.idle, "next round starts")
			_a.position = Vector3(0.0, 0.0, 0.7)
			_b.position = Vector3(0.0, 0.0, -0.7)
	_check(_b.state == _b.dead, "duel stops after two wins")

	_duel.call("toggle_loadout", _b)
	_check(_b.loadout.has_shield and not _a.loadout.has_shield, "loadouts switch per fighter")
	_check(_b.loadout.move_speed < _a.loadout.move_speed, "shield is slower")
	_check(_b.loadout.chip_fraction < _a.loadout.chip_fraction, "shield takes less chip")
	_duel.call("toggle_loadout", _b)

	_test_holding_block()
	_test_guard_break_recovery()
	_test_bounce()
	await _test_walls()
	_test_late_block()
	_test_chain()
	_test_press_after_miss()
	_test_riposte()
	_test_blocked_cost()
	await _test_leap()
	_test_state_look()
	_test_parried_dodge()
	_test_stale_bounce()
	_test_chip()
	_test_blocking_rules()
	_test_dodge_cut()
	_test_punish()
	_test_regen_curve()
	_test_charge()
	_test_exhaustion()
	_test_real_hits()
	await _test_paused_input()
	_test_start_options()


func _test_holding_block() -> void:
	for action: StringName in [&"light", &"dodge"]:
		_fresh()
		_a.block_held = true
		_tick(STEP)
		_a.press(action)
		_tick(2.0)
		_check(_a.state == _a.block and not _a.block.can_parry, "no parry after %s" % action)


func _test_guard_break_recovery() -> void:
	var t: Tuning = _a.tuning
	_fresh()
	_b.block_held = true
	_tick(STEP)
	_b.stamina = 1.0
	_b.receive_hit(_a, false)
	_tick(t.guard_break_stagger + 0.5)
	_check(_b.state == _b.block and _b.stamina > 5.0, "can block again after a guard break")


func _test_bounce() -> void:
	var hit: float = _a.loadout.light_windup
	_fresh()
	_b.block_held = true
	_tick(STEP)
	_swing(_a)
	_b.receive_hit(_a, false)
	_a.attack.time = hit + _a.loadout.follow_time
	_check((_a.call("_swing_pose") as Vector2).x < -30.0, "a blocked blade springs back")

	_fresh()
	_swing(_a)
	_guard(_b)
	_tick(STEP * 2.0)
	_b.receive_hit(_a, false)
	_check(_a.bounce == _a.tuning.parry_bounce, "a parry knocks the blade further")
	_tick(_a.tuning.parried_stagger + STEP * 2.0)
	_check(_a.bounce == 0.0, "the blade recovers")


## Walks into each of the eight walls; no gap may let a fighter out.
func _test_walls() -> void:
	for i: int in 16:
		_fresh()
		_b.position = Vector3(0.0, 0.0, 100.0)
		_a.position = Vector3.ZERO
		var heading: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0)
		_a.locked_on = false
		for frame: int in 450:
			await physics_frame
			_a.move_dir = heading
			_a.tick(STEP)
		var far: float = _a.position.length()
		_check(far > 9.0 and far < 10.9, "wall holds at heading %d, reached %.2f" % [i, far])
	_a.locked_on = true


func _test_late_block() -> void:
	_fresh()
	_swing(_a)
	_a.attack.time = _a.loadout.light_windup + 0.06
	var hand: float = (_a.call("_swing_pose") as Vector2).x
	var wrist: float = _a.call("_whip")
	_b.change(_b.block)
	_b.block.can_parry = false
	_check(_b.receive_hit(_a, false) == &"blocked", "the late swing is blocked")
	_check(absf((_a.call("_swing_pose") as Vector2).x - hand) < 1.0, "a late block moves no hand")
	_check(absf((_a.call("_whip") as float) - wrist) < 1.0, "a late block moves no wrist")


func _test_chain() -> void:
	var w: Loadout = _a.loadout
	_fresh()
	_swing(_a)
	_a.press(&"light")
	_duel.call("_resolve_hits")
	var before: float = _b.health
	var stamina: float = _a.stamina
	var blade: float = 0.0
	for i: int in 240:
		if _a.attack.chained:
			break
		blade = (_a.call("blade_pose") as Vector2).x
		_tick(STEP)
	_check(_a.attack.chained == 1 and _a.attack.windup() == w.chain_windup, "a landed swing chains")
	_check(_a.stamina == stamina, "nothing is paid before the strike")
	_check(absf((_a.call("blade_pose") as Vector2).x - blade) < 6.0, "no blade jump into the chain")

	_a.press(&"light")
	_tick(w.chain_windup + STEP)
	_check(_a.stamina == stamina - w.light_cost, "the second swing costs stamina")
	_duel.call("_resolve_hits")
	_check(_b.health < before, "the second swing lands")
	for i: int in 240:
		if _a.attack.chained == 2:
			break
		_tick(STEP)
	_check(_a.attack.chained == 2, "a chain reaches a third swing")
	_a.press(&"light")
	_tick(w.chain_windup + STEP)
	_duel.call("_resolve_hits")
	stamina = _a.stamina
	# Just past the second swing's active window, where a third would have started.
	while _a.attack.time < w.chain_windup + w.light_active:
		_tick(STEP)
	_tick(STEP)
	_check(_a.stamina == stamina and _a.attack.time > w.chain_windup, "a chain stops at three")

	for case: String in ["miss", "heavy", "no stamina", "blocked"]:
		_fresh()
		if case == "no stamina":
			_a.stamina = w.light_cost
		if case == "blocked":
			_b.block_held = true
			_tick(STEP)
			_b.block.can_parry = false
		_swing(_a, case == "heavy")
		_a.press(&"light")
		if case != "miss":
			_duel.call("_resolve_hits")
		_tick(STEP)
		_to_recovery()
		_check(not _a.attack.chained, "no chain: " + case)

	# A landed riposte flows on like a light swing.
	_parry()
	_b.press(&"light")
	_tick(STEP)
	_tick(w.riposte_windup)
	_check(_b.attack.riposte, "set-up riposte")
	_b.press(&"light")
	_duel.call("_resolve_hits")
	for i: int in 240:
		if _b.attack.chained:
			break
		_tick(STEP)
	_check(_b.attack.chained, "a landed riposte chains")


## A light press late in a missed swing still starts the next one.
func _test_press_after_miss() -> void:
	_fresh()
	_swing(_a)
	_tick(_a.attack.active() + _a.attack.recovery())
	_a.press(&"light")
	_tick(0.1)
	_check(_a.state == _a.attack and not _a.attack.chained, "a press after a miss is kept")


func _test_riposte() -> void:
	var t: Tuning = _a.tuning
	var w: Loadout = _b.loadout

	_parry()
	_b.press(&"light")
	_tick(STEP)
	_check(_b.attack.riposte and _b.attack.windup() == w.riposte_windup, "a parry allows a riposte")
	# Press once free again, so this would be a parry against any other swing.
	_tick(t.parried_stagger)
	_a.block_held = true
	_a.press(&"block")
	_tick(STEP)
	_check(_a.block.parry_open(), "the parried fighter has a live parry window")
	var health: float = _a.health
	var result: StringName = _a.receive_hit(_b, false)
	_check(result == &"blocked", "a riposte can be blocked, not parried: " + result)
	_check(_a.health > health - w.light_damage, "the block takes the riposte")

	_parry()
	_tick(t.riposte_window + STEP * 2.0)
	_b.press(&"light")
	_tick(STEP)
	_check(_b.state == _b.attack and not _b.attack.riposte, "the riposte window closes")

	_parry()
	_b.press(&"heavy")
	_tick(STEP)
	_check(not _b.attack.riposte and _b.riposte_left == 0.0, "a heavy is not a riposte")

	var share: float = t.ai_riposte_share
	var rate: float = t.ai_attack_rate
	# Eager enough to swing on any frame it is allowed to.
	t.ai_attack_rate = 1000.0
	t.ai_riposte_share = 1.0
	_parry()
	AiController.new(3).drive(_b, _a, STEP)
	_tick(STEP)
	_check(_b.state == _b.attack and _b.attack.riposte, "the opponent ripostes")

	t.ai_riposte_share = 0.0
	var stagger: float = t.parried_stagger
	var reaction: float = t.ai_reaction
	# Long enough to be punished.
	t.parried_stagger = 0.4
	# Reaction and attack rate: first only the punish can swing, then only the normal path.
	for case: Vector2 in [Vector2(0.05, 0.0), Vector2(1.0, 1000.0)]:
		t.ai_reaction = case.x
		t.ai_attack_rate = case.y
		_parry()
		var passive: AiController = AiController.new(3)
		for i: int in 12:
			passive.drive(_b, _a, STEP)
			_tick(STEP)
		_check(
			_b.state == _b.attack and _b.attack.heavy and not _b.attack.riposte,
			"passing on the counter, the opponent swings heavy (reaction %.2f)" % case.x
		)
	t.parried_stagger = stagger
	t.ai_reaction = reaction
	t.ai_riposte_share = share
	t.ai_attack_rate = rate


func _test_blocked_cost() -> void:
	var w: Loadout = _a.loadout
	for heavy: bool in [false, true]:
		_fresh()
		_b.block_held = true
		_tick(STEP)
		_b.block.can_parry = false
		_swing(_a, heavy)
		var stamina: float = _a.stamina
		_b.receive_hit(_a, heavy)
		var cost: float = w.heavy_cost if heavy else w.light_cost
		var paid: float = stamina - _a.stamina
		_check(
			paid > 0.0 and paid == cost * w.blocked_extra_cost,
			"a blocked swing costs more: %.1f" % paid
		)

	# A guard that breaks did not stop the swing, so it can still chain.
	_fresh()
	_b.block_held = true
	_tick(STEP)
	_b.block.can_parry = false
	_swing(_a)
	_b.stamina = 1.0
	_check(_b.receive_hit(_a, false) == &"guard_break", "set-up guard break")
	_check(_a.attack.landed, "a guard break can chain")


func _test_parried_dodge() -> void:
	var t: Tuning = _a.tuning
	# Its own values, so a slider tuned in play cannot fail it.
	var stagger: float = t.parried_stagger
	var delay: float = t.parried_dodge_delay
	t.parried_stagger = 0.45
	t.parried_dodge_delay = 0.2
	_parry()
	_a.move_dir = Vector3.BACK
	_a.block_held = true
	for action: StringName in [&"light", &"block", &"dodge"]:
		_a.press(action)
		_tick(STEP)
		_check(_a.state == _a.stagger, "locked right after being parried: " + action)
	_check(_a.velocity == Vector3.ZERO, "a parried fighter cannot walk away")
	_tick(t.parried_dodge_delay)
	_a.press(&"block")
	_tick(STEP)
	_check(_a.state == _a.stagger, "only a dodge gets out early")
	_a.press(&"dodge")
	_tick(STEP)
	_check(_a.state == _a.dodge, "the dodge opens before the stagger ends")
	var paid: float = t.max_stamina - _a.loadout.light_cost - _a.stamina
	_check(is_equal_approx(paid, t.parried_dodge_cost), "escaping has its own cost: %f" % paid)
	var from: Vector3 = _a.position
	var moved: float = 0.0
	while _a.state == _a.dodge:
		moved += _a.velocity.length() * STEP
		_tick(STEP)
	_check(moved < t.parried_dodge_distance * 1.1, "and is a short one: %.2f m" % moved)
	_check(_a.position != from, "it moves the fighter")

	_parry()
	_a.stamina = 0.0
	_tick(t.parried_dodge_delay + STEP * 2.0)
	_a.press(&"dodge")
	_tick(STEP)
	_check(_a.state == _a.stagger, "no way out without stamina")
	_a.stamina = 50.0
	_a.exhaustion = 1.0
	_a.press(&"dodge")
	_tick(STEP)
	_check(_a.state == _a.stagger, "no way out while exhausted")

	_fresh()
	_a.receive_hit(_b, false)
	_a.press(&"dodge")
	_tick(STEP)
	_check(_a.state == _a.stagger, "a hit cannot be dodged out of")
	_tick(t.hit_stagger)
	_a.press(&"dodge")
	_tick(STEP)
	_check(_a.dodge.distance == t.dodge_distance, "a normal dodge keeps its full distance")
	t.parried_stagger = stagger
	t.parried_dodge_delay = delay


func _test_stale_bounce() -> void:
	_fresh()
	_a.stamina = _a.loadout.light_cost
	_swing(_a)
	_b.change(_b.block)
	_b.block.can_parry = false
	_b.receive_hit(_a, false)
	for i: int in 240:
		if _a.state != _a.exhausted:
			_tick(STEP)
	_check(_a.state == _a.exhausted, "the blocked swing exhausts")
	_a.receive_hit(_b, false)
	_check(_a.bounce == 0.0, "an old block does not show as a parry on a later hit")


func _test_chip() -> void:
	_fresh()
	_b.block_held = true
	_tick(STEP)
	_b.health = 2.0
	_check(_b.receive_hit(_a, false) == &"blocked" and _b.health == 1.0, "chip never kills")

	_fresh()
	_b.block_held = true
	_tick(1.0)
	_check(_b.stamina == _a.tuning.max_stamina, "blocking while still is free")
	_b.move_dir = Vector3.RIGHT
	_tick(1.0)
	var lost: float = _a.tuning.max_stamina - _b.stamina
	_check(
		absf(lost - _a.tuning.block_stamina_drain) < 0.2, "moving while blocking drains slightly"
	)
	_b.stamina = 0.01
	_tick(STEP)
	_check(_b.state == _b.exhausted, "draining out while blocking exhausts")


func _test_blocking_rules() -> void:
	var w: Loadout = _a.loadout
	_fresh()
	_b.block_held = true
	_tick(STEP)
	_swing(_a, true)
	var stamina: float = _b.stamina
	_b.receive_hit(_a, true)
	_check(_b.stamina == stamina - w.heavy_block_drain, "heavy drains a blocker more")
	_check(_a.attack.extra_recovery == w.blocked_recovery, "a blocked swing recovers longer")

	_fresh()
	_b.block_held = true
	_tick(STEP)
	_b.rotation.y += PI
	_check(_b.receive_hit(_a, false) == &"hit", "block does not cover the back")


func _test_exhaustion() -> void:
	var t: Tuning = _a.tuning
	_fresh()
	_b.press(&"dodge")
	_tick(t.dodge_iframes + STEP * 2.0)
	_check(_b.receive_hit(_a, false) == &"hit", "dodge invulnerability ends")

	_fresh()
	_a.stamina = 1.0
	_a.press(&"heavy")
	_tick(STEP * 2.0)
	_guard(_a)
	_tick(STEP)
	_check(_a.state == _a.block and _a.stamina == 1.0, "a swing not yet paid for can be cancelled")

	_fresh()
	_a.stamina = 1.0
	_a.press(&"dodge")
	_tick(t.dodge_time + STEP * 2.0)
	_a.receive_hit(_b, false)
	_tick(t.hit_stagger + STEP * 2.0)
	_check(_a.state == _a.idle, "a clean hit ends exhaustion")

	_fresh()
	_b.block_held = true
	_tick(STEP)
	_b.stamina = 1.0
	_b.receive_hit(_a, false)
	_tick(t.guard_break_stagger + STEP * 2.0)
	_check(_b.state != _b.exhausted, "guard break adds no exhaustion")


## Hits resolved by the duel itself.
func _test_real_hits() -> void:
	var t: Tuning = _a.tuning
	var w: Loadout = _a.loadout
	(_duel.get("ai") as AiController).mode = AiController.Mode.IDLE
	_fresh()
	_a.press(&"light")
	_b.press(&"light")
	_frames(w.light_windup + w.light_active)
	var expected: float = t.max_health - w.light_damage
	_check(_a.health == expected and _b.health == expected, "a trade hurts both, once")

	var distance: float = t.dodge_distance
	var iframes: float = t.dodge_iframes
	t.dodge_distance = 0.01
	t.dodge_iframes = STEP * 3.0
	_fresh()
	_a.press(&"light")
	_frames(w.light_windup - STEP)
	_b.press(&"dodge")
	_frames(w.light_active)
	_check(_b.health == expected, "a dodged swing can still land when invulnerability ends")
	t.dodge_distance = distance
	t.dodge_iframes = iframes


func _test_paused_input() -> void:
	_fresh()
	_duel.set("paused", true)
	# A simulated press counts as "just pressed" in the following physics frame.
	Input.action_press(&"light")
	await physics_frame
	_duel.call("_physics_process", STEP)
	Input.action_release(&"light")
	_check(_a.buffered == &"light", "a press while paused is kept")
	_duel.set("step_once", true)
	_duel.call("_physics_process", STEP)
	_check(_a.state == _a.attack, "the next step uses it")
	_duel.set("paused", false)


## Ticks until the attacker's current swing is in recovery or has chained.
func _to_recovery() -> void:
	for i: int in 240:
		if _a.state != _a.attack or _a.attack.chained:
			return
		if _a.attack.phase() == AttackState.Phase.RECOVERY:
			return
		_tick(STEP)


## _b parries a swing from _a, and _a's stagger starts.
func _parry() -> void:
	_fresh()
	_swing(_a)
	_guard(_b)
	_tick(STEP)
	_check(_b.receive_hit(_a, false) == &"parried", "set-up parry")
	_b.block_held = false


func _test_start_options() -> void:
	var ai: AiController = _duel.get("ai")
	var spawn: Vector3 = _duel.get("spawn")
	_duel.call("apply_options", PackedStringArray(["build/shot.png", "60"]))
	_check(_duel.get("spawn") == spawn and spawn.z == 3.0, "default distance is unchanged")
	var sword: Loadout = _a.loadout

	var good: PackedStringArray = [
		"--opponent=attack_only", "--you=shield", "--them=sword", "--distance=2", "--seed=7"
	]
	_check((_duel.call("apply_options", good) as PackedStringArray).is_empty(), "options accepted")
	var bad: PackedStringArray = [
		"--opponent=bogus",
		"--you=axe",
		"--them",
		"--distance=0.5",
		"--distance=50",
		"--distance=nan",
		"--seed=1.5",
		"--speed=2",
	]
	var problems: PackedStringArray = _duel.call("apply_options", bad)
	_check(problems.size() == bad.size(), "every bad option is reported: %s" % problems)
	# Applied by the good set and untouched by the bad one.
	_duel.call("restart")
	_check(ai.mode == AiController.Mode.ATTACK_ONLY and ai.rng.seed == 7, "mode and seed apply")
	_check(_a.loadout.has_shield and not _b.loadout.has_shield, "loadouts apply")
	_check(_a.position.distance_to(_b.position) == 2.0, "distance applies after a restart")

	ai.mode = AiController.Mode.NORMAL
	ai.rng.seed = 1
	_a.loadout = sword
	_b.loadout = sword
	_duel.set("spawn", spawn)


func _test_leap() -> void:
	var t: Tuning = _a.tuning
	var w: Loadout = _a.loadout
	_fresh()
	_a.press(&"jump")
	_tick(STEP * 2.0)
	_check(_a.state == _a.jump, "jump leaves the ground")
	_check(is_equal_approx(_a.stamina, t.max_stamina - t.jump_cost), "jumping costs stamina")
	_a.press(&"dodge")
	_a.block_held = true
	_tick(STEP * 2.0)
	_check(_a.state == _a.jump, "no dodge or block in the air")
	_a.block_held = false
	_swing(_b)
	_check(_a.receive_hit(_b, false) == &"hit", "a jump does not avoid a swing")

	_fresh()
	_a.press(&"jump")
	_tick(t.jump_attack_window + STEP * 2.0)
	_a.press(&"light")
	_tick(STEP)
	_check(_a.state == _a.jump, "too late in the jump to leap")
	_tick(t.jump_time + t.jump_landing - t.jump_attack_window)
	_check(_a.state != _a.jump, "a jump ends")

	_fresh()
	_a.riposte_left = t.riposte_window
	_a.press(&"jump")
	_tick(STEP)
	_check(_a.riposte_left == 0.0, "jumping gives up a riposte")

	_check(w.leap_damage > w.light_damage, "a leap always beats a light attack")

	# Both buttons at about the same time, in either order, cost and do the same.
	for order: Array in [["jump", "light"], ["light", "jump"], ["heavy", "jump"]]:
		for apart: int in [0, 1, 4]:
			_fresh()
			_a.press(StringName(order[0]))
			_tick(STEP * apart)
			_a.press(StringName(order[1]))
			_tick(STEP * 3.0)
			var name: String = "%s, %d steps apart" % [order, apart]
			_check(_a.state == _a.attack and _a.attack.leap, "leaps: " + name)
			_tick(w.leap_windup)
			var spent: float = t.max_stamina - _a.stamina
			_check(is_equal_approx(spent, t.jump_cost + w.leap_cost), "same cost: " + name)

	# Extra presses do not lose the leap.
	for presses: Array in [["jump", "jump", "light"], ["jump", "light", "light"]]:
		_fresh()
		for action: String in presses:
			_a.press(StringName(action))
		_tick(STEP * 2.0)
		_check(_a.state == _a.attack and _a.attack.leap, "leaps: %s" % [presses])
	for apart: int in [0, 1]:
		_fresh()
		_a.stamina = t.jump_cost - 1.0
		_a.press(&"jump")
		_tick(STEP * apart)
		_a.press(&"light")
		_tick(STEP * 2.0)
		_check(_a.state == _a.attack and _a.attack.leap, "the last stamina still buys a leap")
		while _a.state == _a.attack:
			_tick(STEP)
		_check(_a.state == _a.exhausted, "and then exhausts")

	# A swing under way, a riposte and a chain are not taken back.
	_fresh()
	_a.press(&"light")
	_tick(t.leap_press_gap + STEP * 2.0)
	_a.press(&"jump")
	_tick(STEP)
	_check(_a.state == _a.attack and not _a.attack.leap, "too late to turn a swing into a leap")
	_fresh()
	_a.riposte_left = t.riposte_window
	_a.press(&"light")
	_tick(STEP)
	_a.press(&"jump")
	_tick(STEP)
	_check(_a.state == _a.attack and _a.attack.riposte, "a riposte stays a riposte")
	_fresh()
	_swing(_a)
	_b.receive_hit(_a, false)
	_a.attack.has_hit = true
	_a.press(&"light")
	while not _a.attack.chained and _a.state == _a.attack:
		_tick(STEP)
	_a.press(&"jump")
	_tick(STEP)
	_check(_a.state == _a.attack and _a.attack.chained, "a chain stays a chain")

	_fresh()
	_a.block_held = true
	_tick(STEP * 2.0)
	_a.press(&"jump")
	_tick(STEP)
	_check(_a.state == _a.jump, "a guard can jump")

	# Pressed in the middle of a dodge.
	_fresh()
	_a.press(&"dodge")
	_tick(t.dodge_iframes - 0.08)
	_a.press(&"jump")
	_a.press(&"light")
	_tick(STEP)
	_check(_a.state == _a.dodge, "the dodge keeps its invulnerable part")
	_tick(0.12)
	_check(_a.state == _a.attack and _a.attack.leap, "a dodge flows into a leap")

	# What the target is doing decides the damage.
	for case: String in ["idle", "blocking", "swinging", "staggered", "exhausted", "jumping"]:
		_fresh()
		_leap(_a)
		match case:
			"blocking":
				_b.block_held = true
				_tick(STEP)
				_b.block.can_parry = false
			"swinging":
				_b.press(&"heavy")
				_tick(STEP)
			"staggered":
				_b.stun(1.0)
			"exhausted":
				_b.exhaustion = 1.0
				_b.change(_b.idle)
			"jumping":
				_b.press(&"jump")
				_tick(STEP)
		_check(_a.can_hit(_b), "the leap reaches: " + case)
		_b.receive_hit(_a, false)
		var quick: bool = _a.attack.left() < t.hit_stagger
		_check(quick == (case != "blocking"), "only a clean leap recovers quickly: " + case)
		var cost: float = t.jump_cost + w.leap_cost * (2.0 if case == "blocking" else 1.0)
		var paid: float = t.max_stamina - _a.stamina
		_check(is_equal_approx(paid, cost), "leap cost while %s: %f" % [case, paid])
		var expected: float = w.leap_open_damage
		if case == "idle":
			expected = w.leap_damage
		elif case == "blocking":
			expected = w.leap_damage * w.chip_fraction
		var taken: float = t.max_health - _b.health
		_check(is_equal_approx(taken, expected), "leap damage while %s: %f" % [case, taken])

	_fresh()
	_leap(_a)
	_guard(_b)
	_tick(STEP)
	_check(_b.receive_hit(_a, false) == &"parried", "a leap can be parried")

	# Real physics steps: the leap has to cover ground, straight, and stay committed.
	_fresh()
	_a.position.z = 4.0
	_a.press(&"jump")
	var step: float = 1.0 / Engine.physics_ticks_per_second
	for i: int in roundi((w.leap_windup + 0.1) / step):
		await physics_frame
		if i == 3:
			_a.press(&"heavy")
		elif i > 3:
			_a.press(&"dodge")
			_b.position.x = 3.0
		_a.tick(step)
	_check(
		_a.state == _a.attack and _a.attack.leap, "either attack leaps, and it cannot be cancelled"
	)
	_check(absf(4.0 - _a.position.z - w.leap_distance) < 0.05, "leaps forward: %s" % _a.position)
	_check(absf(_a.position.x) < 0.01, "a leap does not follow a sidestep")


func _test_state_look() -> void:
	_fresh()
	_check(StateLook.word(_a) == "", "no word when idle")
	var seen: Array[String] = []
	for press: String in ["light", "heavy", "block", "dodge", "jump"]:
		_fresh()
		_a.press(StringName(press))
		_a.block_held = press == "block"
		for i: int in roundi(1.5 / STEP):
			_tick(STEP)
			var word: String = StateLook.word(_a)
			if word != "" and word not in seen:
				seen.append(word)
				_check(StateLook.COLORS.has(word), "has a colour: " + word)
	for word: String in [
		"LIGHT", "HEAVY", "STRIKE", "RECOVERING", "PARRY", "BLOCK", "DODGE", "JUMP"
	]:
		_check(word in seen, "shown: " + word)
	_fresh()
	_a.stun(1.0)
	_a.stagger.escapable = true
	_check(StateLook.word(_a) == "PARRIED", "being parried has its own word")


func _test_dodge_cut() -> void:
	var t: Tuning = _a.tuning
	var w: Loadout = _a.loadout
	_fresh()
	_a.press(&"dodge")
	_tick(t.dodge_iframes)
	_a.press(&"light")
	_tick(STEP * 2.0)
	_check(
		_a.state == _a.attack and _a.attack.windup() == w.dodge_windup, "a dodge flows into a cut"
	)

	_fresh()
	_a.press(&"dodge")
	_tick(t.dodge_time + t.dodge_attack_window + STEP * 2.0)
	_a.press(&"light")
	_tick(STEP)
	_check(_a.state == _a.attack and not _a.attack.from_dodge, "the quick cut window closes")

	for weapon: Loadout in [_a.loadout, _b.loadout]:
		_check(
			weapon.light_active + weapon.chain_windup > t.hit_stagger,
			"a chained cut can still be answered"
		)


func _test_punish() -> void:
	var t: Tuning = _a.tuning
	var damage: float = _a.loadout.light_damage * t.punish_damage_scale
	for case: String in ["recovering", "exhausted"]:
		_fresh()
		if case == "exhausted":
			_b.exhaustion = 1.0
			_b.change(_b.exhausted)
		else:
			_swing(_b)
			_b.attack.time = _b.attack.windup() + _b.attack.active()
		_b.receive_hit(_a, false)
		_check(is_equal_approx(_b.health, t.max_health - damage), "punish damage: " + case)

	_fresh()
	_b.stamina = 1.0
	_b.spend(1.0)
	_b.change(_b.exhausted)
	_b.receive_hit(_a, false)
	var health: float = _b.health
	_tick(t.hit_stagger + STEP)
	_check(_b.state == _b.idle and _b.stamina > 0.0, "a punish ends exhaustion")
	_b.receive_hit(_a, false)
	_check(is_equal_approx(health - _b.health, _a.loadout.light_damage), "only one punish")

	_fresh()
	_b.stun(t.guard_break_stagger)
	_b.receive_hit(_a, false)
	var pushed: float = 0.0
	while _b.state == _b.stagger:
		_tick(STEP)
		pushed += _b.velocity.length() * STEP
	_check(absf(pushed - t.knockback_distance) < 0.1, "a release knocks back: %f" % pushed)

	_fresh()
	_b.receive_hit(_a, false)
	_tick(STEP)
	_check(_b.velocity.is_zero_approx(), "a plain hit does not")


func _test_regen_curve() -> void:
	var t: Tuning = _a.tuning
	_fresh()
	_a.spend(99.0)
	_tick(t.regen_delay + STEP)
	var from: float = _a.stamina
	_tick(0.25)
	var early: float = _a.stamina - from
	_tick(t.regen_ramp_time)
	from = _a.stamina
	_tick(0.25)
	_check(_a.stamina - from > early, "recovery speeds up")
	_a.spend(1.0)
	_check(_a.regen_scale == t.regen_start_scale, "spending starts the curve again")


func _test_charge() -> void:
	var w: Loadout = _a.loadout
	_fresh()
	_a.heavy_held = true
	_a.press(&"heavy")
	_tick(w.heavy_windup + 0.3)
	_check(_a.attack.charging and not _a.can_hit(_b), "holding delays the strike")
	for way: Vector3 in [Vector3.FORWARD, Vector3.BACK]:
		_a.move_dir = way
		_tick(STEP)
		var pace: float = w.move_speed * w.charge_move_scale
		if way == Vector3.BACK:
			pace *= _a.tuning.retreat_scale
		_check(_a.velocity.is_equal_approx(way * pace), "charging creeps any way")
	_a.move_dir = Vector3.ZERO
	_a.heavy_held = false
	_tick(w.swing_time + STEP)
	_check(_a.can_hit(_b), "letting go strikes")
	var scale: float = _a.attack.damage_scale()
	_b.receive_hit(_a, true)
	_check(scale > 1.0, "a held strike does more")
	_check(
		is_equal_approx(_b.health, _a.tuning.max_health - w.heavy_damage * scale), "charge damage"
	)

	_fresh()
	_a.heavy_held = true
	_a.press(&"heavy")
	_tick(w.heavy_windup + w.charge_max_time + STEP * 2.0)
	_check(not _a.attack.charging and _a.attack.time > _a.attack.hold_at(), "forced release")
	_check(is_equal_approx(_a.attack.damage_scale(), w.charge_damage_scale), "damage caps")
	_a.heavy_held = false

	for held: float in [w.charge_full_time / 2.0, w.charge_full_time]:
		_fresh()
		_b.block_held = true
		_tick(STEP)
		_b.block.can_parry = false
		_swing(_a, true)
		_a.attack.charge = held
		var drain: float = w.heavy_block_drain * lerpf(1.0, w.charge_drain_scale, _a.attack.power())
		var stamina: float = _b.stamina
		var result: StringName = _b.receive_hit(_a, true)
		if held == w.charge_full_time:
			drain = stamina
		_check(is_equal_approx(stamina - _b.stamina, drain), "a charge drains a blocker more")
		var expected: StringName = &"guard_break" if held == w.charge_full_time else &"blocked"
		_check(result == expected, "only a full charge breaks a fresh guard: " + result)

	_fresh()
	_a.heavy_held = true
	_a.press(&"heavy")
	_tick(w.heavy_windup)
	for action: StringName in [&"dodge", &"block"]:
		_a.press(action)
		_tick(STEP)
		_check(_a.state == _a.attack, "no way out of a charge: " + action)
	_a.receive_hit(_b, false)
	_check(_a.state == _a.stagger, "a hit breaks the charge")
	_a.heavy_held = false

	_fresh()
	_a.press(&"light")
	_tick(STEP)
	_a.press(&"block")
	_tick(STEP)
	_check(_a.stamina == _a.tuning.max_stamina, "a swing cut off before the strike is free")
