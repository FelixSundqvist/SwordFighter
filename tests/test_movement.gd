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
	var near: float = w.attack_step_stop
	for apart: float in [near, near + w.attack_step]:
		_fresh()
		_b.position = Vector3(0.0, 0.0, 0.7 - apart)
		_a.press(&"light")
		_tick(STEP)
		var from: Vector3 = _a.position
		_tick(w.light_windup)
		var moved: float = _a.position.distance_to(from)
		if apart > near:
			# The step starts and ends between two ticks.
			var tick: float = w.attack_step * STEP / (w.light_windup * (1.0 - w.cancel_fraction))
			_check(absf(moved - w.attack_step) < tick * 2.0, "a swing steps in: %f" % moved)
		else:
			_check(moved < 0.05, "and stays put up close: %f" % moved)
