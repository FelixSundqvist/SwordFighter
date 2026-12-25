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
	_tick(_a.loadout.dodge_time)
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
	_check(_b.loadout.light_damage < _a.loadout.light_damage, "shield hits softer")
	_check(_b.loadout.heavy_damage < _a.loadout.heavy_damage, "and its heavy too")
	_fresh()
	_b.block_held = true
	_tick(STEP)
	var whole: float = _b.health
	_check(
		_b.receive_hit(_a, true) == &"blocked" and _b.health == whole, "no chip through a shield"
	)
	_duel.call("toggle_loadout", _b)
	var heavy: Loadout = _b.loadout
	_check(heavy.title == "greatsword" and heavy.reach > _a.loadout.reach, "then the greatsword")
	_duel.call("toggle_loadout", _b)
	_check(_b.loadout == _a.loadout, "and back to the sword")

	_test_shove()
	_test_holding_block()
	_test_guard_break_recovery()
	_test_bounce()
	await _test_walls()
	_test_late_block()
	_test_chain()
	_test_press_after_miss()
	_test_riposte()
	_test_blocked_cost()
	_test_state_look()
	_test_parried_dodge()
	_test_held_riposte()
	_test_stale_bounce()
	_test_chip()
	_test_blocking_rules()
	_test_dodge_cut()
	_test_exhaustion()
	_test_real_hits()
	await _test_paused_input()
	_test_start_options()


## A weapon that shoves makes room on a hit and on a block, but not when parried.
func _test_shove() -> void:
	var sword: Loadout = _a.loadout
	var greatsword: Loadout = _duel.get("GREATSWORD")
	_a.loadout = greatsword
	for case: StringName in [&"hit", &"blocked", &"parried"]:
		_fresh()
		# A guard held since before the swing only blocks; one raised as it lands parries.
		if case == &"blocked":
			_guard(_b)
		_swing(_a)
		if case == &"parried":
			_guard(_b)
			_tick(STEP)
		var from: float = _b.position.z
		var result: StringName = _b.receive_hit(_a, false)
		_tick(_a.tuning.shove_time)
		var moved: float = from - _b.position.z
		var wanted: float = 0.0 if case == &"parried" else greatsword.shove_distance
		_check(result == case and absf(moved - wanted) < 0.1, "%s shoves %.2f m" % [result, moved])
	_a.loadout = sword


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
	_check((_a.view.swing_pose() as Vector2).x > 30.0, "a blocked blade springs back")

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
	var hand: float = (_a.view.swing_pose() as Vector2).x
	var wrist: float = _a.view.whip()
	_b.change(_b.block)
	_b.block.can_parry = false
	_check(_b.receive_hit(_a, false) == &"blocked", "the late swing is blocked")
	_check(absf((_a.view.swing_pose() as Vector2).x - hand) < 1.0, "a late block moves no hand")
	_check(absf((_a.view.whip() as float) - wrist) < 1.0, "a late block moves no wrist")


func _test_chain() -> void:
	var w: Loadout = _a.loadout
	var length: float = w.chain_length
	w.chain_length = 3.0
	_fresh()
	_swing(_a)
	_a.press(&"light")
	_duel.call("_resolve_hits")
	var before: float = _b.health
	var stamina: float = _a.stamina
	var blade: float = 0.0
	for i: int in roundi(4.0 / STEP):
		if _a.attack.chained:
			break
		blade = (_a.view.blade_pose() as Vector2).x
		_tick(STEP)
	_check(_a.attack.chained == 1 and _a.attack.windup() == w.chain_windup, "a landed swing chains")
	_check(_a.stamina == stamina, "nothing is paid before the strike")
	_check(absf((_a.view.blade_pose() as Vector2).x - blade) < 6.0, "no blade jump into the chain")

	_a.press(&"light")
	_tick(w.chain_windup + STEP)
	_check(_a.stamina == stamina - w.light_cost, "the second swing costs stamina")
	_duel.call("_resolve_hits")
	_check(_b.health < before, "the second swing lands")
	for i: int in roundi(4.0 / STEP):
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
	w.chain_length = length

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
	_tick(w.riposte_windup + STEP)
	_check(_b.attack.riposte, "set-up riposte")
	_b.press(&"light")
	_duel.call("_resolve_hits")
	for i: int in roundi(4.0 / STEP):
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
		for i: int in roundi(0.2 / STEP):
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
			paid > 0.0 and is_equal_approx(paid, cost * w.blocked_extra_cost),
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
	var delay: float = _a.loadout.parried_dodge_delay
	t.parried_stagger = 0.45
	_a.loadout.parried_dodge_delay = 0.2
	_parry()
	_a.move_dir = Vector3.BACK
	_a.block_held = true
	for action: StringName in [&"light", &"block", &"dodge"]:
		_a.press(action)
		_tick(STEP)
		_check(_a.state == _a.stagger, "locked right after being parried: " + action)
	_check(_a.velocity == Vector3.ZERO, "a parried fighter cannot walk away")
	_tick(_a.loadout.parried_dodge_delay)
	_a.press(&"block")
	_tick(STEP)
	_check(_a.state == _a.stagger, "only a dodge gets out early")
	_a.press(&"dodge")
	_tick(STEP)
	_check(_a.state == _a.dodge, "the dodge opens before the stagger ends")
	var paid: float = t.max_stamina - _a.loadout.light_cost - _a.stamina
	_check(
		is_equal_approx(paid, _a.loadout.parried_dodge_cost), "escaping has its own cost: %f" % paid
	)
	var from: Vector3 = _a.position
	var moved: float = 0.0
	while _a.state == _a.dodge:
		moved += _a.velocity.length() * STEP
		_tick(STEP)
	_check(moved > _a.loadout.dodge_distance * 0.9, "and goes as far as any dodge: %.2f m" % moved)
	_check(_a.position != from, "it moves the fighter")

	_parry()
	_a.stamina = 0.0
	_tick(_a.loadout.parried_dodge_delay + STEP * 2.0)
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
	t.parried_stagger = stagger
	_a.loadout.parried_dodge_delay = delay


func _test_held_riposte() -> void:
	for wait: float in [0.0, _a.loadout.riposte_held_after + STEP * 2.0]:
		_parry()
		# _b parried, so the counter is _b's.
		_tick(wait)
		_b.press(&"light")
		_tick(STEP)
		_check(_b.attack.riposte and _b.attack.held == (wait > 0.0), "held after %.2f" % wait)


func _test_stale_bounce() -> void:
	_fresh()
	_a.stamina = _a.loadout.light_cost
	_swing(_a)
	_b.change(_b.block)
	_b.block.can_parry = false
	_b.receive_hit(_a, false)
	for i: int in roundi(4.0 / STEP):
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
	_tick(_a.loadout.dodge_iframes + STEP * 2.0)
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
	_tick(_a.loadout.dodge_time + STEP * 2.0)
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

	var distance: float = _a.loadout.dodge_distance
	var iframes: float = _a.loadout.dodge_iframes
	_a.loadout.dodge_distance = 0.01
	_a.loadout.dodge_iframes = STEP * 3.0
	_fresh()
	_a.press(&"light")
	_frames(w.light_windup - STEP)
	_b.press(&"dodge")
	_frames(w.light_active)
	_check(_b.health == expected, "a dodged swing can still land when invulnerability ends")
	_a.loadout.dodge_distance = distance
	_a.loadout.dodge_iframes = iframes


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
	for i: int in roundi(4.0 / STEP):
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
		"--opponent=attack_only", "--you=shield", "--them=katana", "--distance=2", "--seed=7"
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
	_tick(_a.loadout.dodge_iframes)
	_a.press(&"light")
	_tick(STEP * 2.0)
	_check(
		_a.state == _a.attack and _a.attack.windup() == w.dodge_windup, "a dodge flows into a cut"
	)

	_fresh()
	_a.press(&"dodge")
	_tick(_a.loadout.dodge_time + _a.loadout.dodge_attack_window + STEP * 2.0)
	_a.press(&"light")
	_tick(STEP)
	_check(_a.state == _a.attack and not _a.attack.from_dodge, "the quick cut window closes")

	for weapon: Loadout in [_a.loadout, _b.loadout]:
		_check(
			weapon.light_active + weapon.chain_windup > t.hit_stagger,
			"a chained cut can still be answered"
		)
