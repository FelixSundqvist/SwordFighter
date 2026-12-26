extends "res://tests/duel_test.gd"
## The jump and the leaping attack.


func _tests() -> void:
	await _test_leap()
	_test_curve()


## The leap's sliders: 1 is even, more holds it back and flattens the arc.
func _test_curve() -> void:
	var w: Loadout = _a.loadout
	var saved: Array[float] = [w.leap_ease, w.leap_flatten]
	var left: Array[float] = []
	var halfway: Array[float] = []
	for curve: float in [1.0, 2.0]:
		w.leap_ease = curve
		w.leap_flatten = curve
		_fresh()
		_a.press(&"jump")
		_tick(STEP)
		_a.press(&"light")
		_tick(STEP)
		_a.attack.time = _a.attack.windup() * 0.5
		left.append(_a.attack.leap_left())
		halfway.append(_a.attack.height())
		_a.attack.time = _a.attack.windup()
		_check(_a.attack.leap_left() == 0.0 and _a.attack.height() == 0.0, "lands at %s" % curve)
	_check(left[1] > left[0], "an eased leap has further to go halfway")
	_check(halfway[1] < halfway[0], "a flattened leap flies lower")
	w.leap_ease = saved[0]
	w.leap_flatten = saved[1]


func _test_leap() -> void:
	var t: Tuning = _a.tuning
	var w: Loadout = _a.loadout
	_fresh()
	_a.press(&"jump")
	_tick(STEP * 2.0)
	_check(_a.state == _a.jump, "jump leaves the ground")
	_check(
		is_equal_approx(_a.stamina, _a.loadout.max_stamina - _a.loadout.jump_cost),
		"jumping costs stamina"
	)
	_a.press(&"dodge")
	_a.block_held = true
	_tick(STEP * 2.0)
	_check(_a.state == _a.jump, "no dodge or block in the air")
	_a.block_held = false
	_swing(_b)
	_check(_a.receive_hit(_b, false) == &"hit", "a jump does not avoid a swing")

	_fresh()
	_a.press(&"jump")
	_tick(_a.loadout.jump_attack_window + STEP * 2.0)
	_a.press(&"light")
	_tick(STEP)
	_check(_a.state == _a.jump, "too late in the jump to leap")
	_tick(_a.loadout.jump_time + _a.loadout.jump_landing - _a.loadout.jump_attack_window)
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
			var spent: float = _a.loadout.max_stamina - _a.stamina
			_check(is_equal_approx(spent, _a.loadout.jump_cost + w.leap_cost), "same cost: " + name)

	# Extra presses do not lose the leap.
	for presses: Array in [["jump", "jump", "light"], ["jump", "light", "light"]]:
		_fresh()
		for action: String in presses:
			_a.press(StringName(action))
		_tick(STEP * 2.0)
		_check(_a.state == _a.attack and _a.attack.leap, "leaps: %s" % [presses])
	for apart: int in [0, 1]:
		_fresh()
		_a.stamina = _a.loadout.jump_cost - 1.0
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
	_tick(_a.loadout.dodge_iframes - 0.08)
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
		var cost: float = _a.loadout.jump_cost + w.leap_cost
		if case == "blocking":
			cost += w.leap_cost * w.blocked_extra_cost
		var paid: float = _a.loadout.max_stamina - _a.stamina
		_check(is_equal_approx(paid, cost), "leap cost while %s: %f" % [case, paid])
		var expected: float = w.leap_open_damage
		if case == "idle":
			expected = w.leap_damage
		elif case == "blocking":
			expected = w.leap_damage * w.chip_fraction
		var taken: float = _a.loadout.max_health - _b.health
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
