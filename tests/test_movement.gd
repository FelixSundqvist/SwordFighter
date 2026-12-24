extends "res://tests/duel_test.gd"
## Walking and stepping.


func _tests() -> void:
	_test_retreat()
	_test_attack_step()


func _test_retreat() -> void:
	var speed: float = _a.loadout.move_speed
	# Towards, away and across; the opponent is straight ahead.
	for case: Array in [
		[Vector3.FORWARD, 1.0], [Vector3.BACK, _a.tuning.retreat_scale], [Vector3.RIGHT, 1.0]
	]:
		_fresh()
		_a.move_dir = case[0]
		_tick(STEP)
		var pace: float = _a.velocity.length()
		_check(absf(pace - speed * case[1]) < 0.05, "walking %s: %f" % [case[0], pace])
	_a.move_dir = Vector3.ZERO


func _test_attack_step() -> void:
	var w: Loadout = _a.loadout
	var stop: float = w.attack_step_stop
	# Bodies are pushed apart below about 1.6 m, so the near case needs a wider stop to be seen.
	w.attack_step_stop = 2.0
	for apart: float in [1.8, 2.6]:
		_fresh()
		_b.position = Vector3(0.0, 0.0, 0.7 - apart)
		_a.press(&"light")
		_tick(STEP)
		var moved: float = 0.0
		while _a.attack.time < w.light_windup:
			_tick(STEP)
			moved += _a.velocity.length() * STEP
		if apart > w.attack_step_stop:
			_check(moved > 0.8, "a swing steps towards a far opponent: %f" % moved)
		else:
			_check(moved < 0.05, "and stays put up close: %f" % moved)
	w.attack_step_stop = stop
