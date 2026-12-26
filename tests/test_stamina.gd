extends "res://tests/duel_test.gd"
## Punishing, stamina recovery and the charged heavy.


func _tests() -> void:
	_test_punish()
	_test_regen_curve()
	_test_charge()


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
		_check(is_equal_approx(_b.health, _a.loadout.max_health - damage), "punish damage: " + case)

	# In the back it does more, but not on top of a punish.
	for exhausted: bool in [false, true]:
		_fresh()
		# Set by entering a swing, which this test skips.
		_a.attack.from_behind = false
		_b.rotate_y(PI)
		if exhausted:
			_b.exhaustion = 1.0
			_b.change(_b.exhausted)
		_b.receive_hit(_a, false)
		var scale: float = t.punish_damage_scale if exhausted else t.back_damage_scale
		var left: float = _a.loadout.max_health - _a.loadout.light_damage * scale
		_check(is_equal_approx(_b.health, left), "back damage, exhausted %s" % exhausted)
		_check(_a.attack.from_behind != exhausted, "named as a back hit only alone")
		_b.rotate_y(PI)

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

	# The move that took the last stamina is still going: not bent over yet, so no punish.
	_fresh()
	_b.stamina = 1.0
	_b.spend(1.0)
	_b.receive_hit(_a, false)
	var plain: float = _a.loadout.max_health - _a.loadout.light_damage
	_check(is_equal_approx(_b.health, plain) and not _a.attack.released, "no early punish")
	_tick(t.hit_stagger + STEP)
	_check(_b.state == _b.exhausted, "and the exhaustion still comes")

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
	_tick(_a.loadout.regen_delay + STEP)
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
		is_equal_approx(_b.health, _a.loadout.max_health - w.heavy_damage * scale), "charge damage"
	)

	_fresh()
	_a.heavy_held = true
	_a.press(&"heavy")
	_tick(w.heavy_windup + w.charge_max_time + STEP * 2.0)
	_check(not _a.attack.charging and _a.attack.time > _a.attack.swing_start(), "forced release")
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
	_check(_a.stamina == _a.loadout.max_stamina, "a swing cut off before the strike is free")
