extends "res://tests/duel_test.gd"
## The computer opponent.


func _tests() -> void:
	# First, while the shared tuning still has its real values.
	_test_ai_versus_ai()
	var t: Tuning = _a.tuning
	_fresh()
	var ai: AiController = AiController.new(1)
	ai.mode = AiController.Mode.ATTACK_ONLY
	_a.clock = 0.0
	_b.clock = 0.0
	for i: int in roundi((t.ai_wait - 0.1) / STEP):
		ai.drive(_b, _a, STEP)
		_b.tick(STEP)
		_check(_b.state != _b.attack, "opponent holds back at round start")

	t.ai_defend_chance = 1.0
	var results: Dictionary = _swing_at_ai(AiController.new(2), -0.7)
	var parries: int = results.get(&"parried", 0)
	var blocks: int = results.get(&"blocked", 0)
	_check(parries > 5 and blocks > parries, "opponent parries some blocks, not most: %s" % results)

	_test_ai_leaps()
	_test_ai_cannot_dodge()
	await _test_after_a_parry()
	_test_ai_escape()
	_test_ai_adapts()
	_test_ai_sees_held_counter()
	_test_punish()
	_test_against_a_jump()
	_test_ai_chain()
	_test_held_modes()
	_test_ai_charge()
	_test_avoidant()
	_test_riposte_mode()
	_test_shield_parry_rate()


func _test_ai_versus_ai() -> void:
	var enemy_ai: AiController = _duel.get("ai")
	_duel.call("restart")
	var start: Vector3 = _a.position
	_frames(1.0)
	_check(_a.position == start and _a.state == _a.idle, "no computer drives the player")

	var first: Array = _play_ai_duel()
	_check((first[0] as Array).max() == 2, "two computer fighters finish a duel: %s" % [first])
	_check(first == _play_ai_duel(), "the same seeds give the same duel")

	_duel.set("ai", enemy_ai)
	_duel.set("player_ai", null)
	_duel.call("restart")


## Wins, length and health left of one seeded computer against computer duel.
# shortcut: no real physics steps, so fighters collide with stale bodies; see tools/balance.gd.
func _play_ai_duel() -> Array:
	_duel.set("player_ai", AiController.new(11))
	_duel.set("ai", AiController.new(12))
	_duel.call("restart")
	var wins: Array = _duel.get("wins")
	var frames: int = 0
	while wins.max() < 2 and frames < 36000:
		_duel.call("_physics_process", STEP)
		frames += 1
	return [wins.duplicate(), frames, _a.health, _b.health]


func _test_ai_cannot_dodge() -> void:
	var t: Tuning = _a.tuning
	var share: float = t.ai_dodge_share
	var chance: float = t.ai_parry_chance
	var defend: float = t.ai_defend_chance
	t.ai_dodge_share = 1.0
	t.ai_parry_chance = 0.0
	t.ai_defend_chance = 1.0
	_fresh()
	_b.dodge_ready_at = 100.0
	var defender: AiController = AiController.new(4)
	_a.press(&"heavy")
	for frame: int in roundi(0.5 / STEP):
		defender.drive(_b, _a, STEP)
		_a.tick(STEP)
		_b.tick(STEP)
	_check(_b.state == _b.block, "blocks when it cannot dodge")
	t.ai_dodge_share = share
	t.ai_parry_chance = chance
	t.ai_defend_chance = defend


## The opponent parries; the player dodges out as soon as that opens.
func _test_after_a_parry() -> void:
	var t: Tuning = _a.tuning
	# Real physics steps: the dodge outlasts the counter by less than two of the coarser ones.
	var step: float = 1.0 / Engine.physics_ticks_per_second
	var share: float = t.ai_riposte_delay_share
	var riposte_share: float = t.ai_riposte_share
	t.ai_riposte_share = 1.0
	for held: bool in [false, true]:
		t.ai_riposte_delay_share = 1.0 if held else 0.0
		_be_parried(_a, _b)
		var ai: AiController = AiController.new(5)
		var results: Array[StringName] = []
		var swings: int = 0
		var swinging: bool = false
		for i: int in roundi(2.0 / step):
			await physics_frame
			if _a.state == _a.stagger and _a.stagger.escapable:
				_a.press(&"dodge")
			ai.drive(_b, _a, step)
			_a.tick(step)
			_b.tick(step)
			if _b.state == _b.attack and not swinging:
				swings += 1
			swinging = _b.state == _b.attack
			if _b.can_hit(_a):
				var result: StringName = _a.receive_hit(_b, _b.attack.heavy)
				_b.attack.has_hit = result != &"dodged"
				results.append(result)
		if held:
			_check(
				results.size() > 0 and results[0] == &"hit",
				"a held riposte catches an early dodge: %s" % [results]
			)
		else:
			_check(results.has(&"dodged"), "an early dodge beats a prompt riposte: %s" % [results])
			_check(swings >= 2, "the opponent presses on after the escape: %d swings" % swings)
	t.ai_riposte_delay_share = share
	t.ai_riposte_share = riposte_share


func _test_ai_adapts() -> void:
	var ai: AiController = AiController.new(8)
	_be_parried(_b, _a)
	ai.drive(_b, _a, STEP)
	ai.drive(_b, _a, STEP)
	var once: float = 1.0 / _b.tuning.ai_adapt_memory
	_check(is_equal_approx(ai.parried_share, once), "a parry is counted once")
	_fresh()
	ai.drive(_b, _a, STEP)
	_swing(_b)
	_b.attack.has_hit = true
	ai.drive(_b, _a, STEP)
	_check(ai.parried_share < once, "a blow that was not parried counts against")


## A held counter lunges further than a plain swing, and is a threat from there.
func _test_ai_sees_held_counter() -> void:
	var w: Loadout = _a.loadout
	var apart: float = w.reach + Fighter.RADIUS + (w.attack_step + w.riposte_held_step) / 2.0
	for held: bool in [false, true]:
		_fresh()
		_b.position.z = _a.position.z - apart
		_a.press(&"light")
		_tick(STEP)
		_a.attack.held = held
		var ai: AiController = AiController.new(3)
		ai.call("_defend", _b, _a, STEP)
		var seen: float = ai.get("_seen_for")
		_check((seen > 0.0) == held, "from %.1f m, a held counter is seen: %s" % [apart, held])


func _test_ai_escape() -> void:
	var t: Tuning = _a.tuning
	var share: float = t.ai_escape_share
	for tries: bool in [true, false]:
		t.ai_escape_share = 1.0 if tries else 0.0
		_be_parried(_b, _a)
		var ai: AiController = AiController.new(6)
		var escaped: bool = false
		for i: int in roundi(t.parried_stagger / STEP) - 1:
			ai.drive(_b, _a, STEP)
			_a.tick(STEP)
			_b.tick(STEP)
			escaped = escaped or _b.state == _b.dodge
		_check(
			escaped == tries, "the opponent dodges out of a parry only when it tries: %s" % tries
		)

	# It has no escape now, so it has to block a counter that comes too late.
	var dodge_share: float = t.ai_dodge_share
	t.ai_dodge_share = 0.0
	_be_parried(_b, _a)
	var guard: AiController = AiController.new(6)
	var result: StringName = &"nothing"
	for i: int in roundi(1.0 / STEP):
		if i == roundi(0.25 / STEP):
			_a.press(&"light")
		guard.drive(_b, _a, STEP)
		_a.tick(STEP)
		_b.tick(STEP)
		if _a.can_hit(_b):
			result = _b.receive_hit(_a, false)
			_a.attack.has_hit = true
	_check(result == &"blocked", "the opponent blocks a late counter: " + result)
	t.ai_dodge_share = dodge_share
	t.ai_escape_share = share


func _be_parried(attacker: Fighter, defender: Fighter) -> void:
	_fresh()
	_swing(attacker)
	_guard(defender)
	_tick(STEP)
	_check(defender.receive_hit(attacker, false) == &"parried", "set-up parry")
	defender.block_held = false


func _test_punish() -> void:
	for case: Array in [["stagger", 1.0, true], ["exhausted", 1.0, true], ["stagger", 0.5, false]]:
		_fresh()
		var opening: float = case[1]
		if case[0] == "stagger":
			_a.stun(opening)
		else:
			_a.exhaustion = opening
			_a.change(_a.idle)
		var punisher: AiController = AiController.new(5)
		# Long enough to react, well inside the usual waiting time.
		for frame: int in roundi((_b.tuning.ai_reaction + 0.05) / STEP):
			punisher.drive(_b, _a, STEP)
			_a.tick(STEP)
			_b.tick(STEP)
		var heavy: bool = case[2]
		_check(
			_b.state == _b.attack and _b.attack.heavy == heavy,
			"opponent punishes %s of %.1fs" % [case[0], opening]
		)


func _test_ai_chain() -> void:
	var share: float = _b.tuning.ai_chain_share
	_b.tuning.ai_chain_share = 1.0
	_fresh()
	_swing(_b)
	_b.attack.landed = true
	AiController.new(3).drive(_b, _a, STEP)
	_check(_b.buffered == &"light", "the opponent follows up a landed swing")
	_b.tuning.ai_chain_share = share

	_fresh()
	_b.block_held = true
	_swing(_a)
	_a.attack.chained = 1
	_a.attack.time = 0.0
	var guard: AiController = AiController.new(3)
	guard.drive(_b, _a, STEP)
	_check(_b.block_held, "the opponent keeps its guard up into a chain")


## The practice mode, played through the duel: get parried, then countered.
func _test_riposte_mode() -> void:
	var ai: AiController = _duel.get("ai")
	var hud: Node = _duel.get_node("Hud")
	var label: Label = hud.get("_riposte")
	var camera: DuelCamera = _duel.get_node("Camera")
	var sounds: Array[String] = []
	var record: Callable = func(sound: String) -> void: sounds.append(sound)
	_duel.connect("sound_played", record)
	ai.mode = AiController.Mode.RIPOSTE
	# Only the mode may cause the counter, and any dodge roll would show.
	var tuning: Tuning = _b.tuning
	var riposte_share: float = tuning.ai_riposte_share
	var dodge_share: float = tuning.ai_dodge_share
	tuning.ai_riposte_share = 0.0
	tuning.ai_dodge_share = 1.0
	tuning.ai_defend_chance = 1.0

	_fresh()
	for i: int in roundi(5.0 / STEP):
		_duel.call("_physics_process", STEP)
	_check(not sounds.has("Swing"), "riposte mode never attacks first")

	for heavy: bool in [false, true, false]:
		_fresh()
		sounds.clear()
		camera._process(1.0)
		_a.press(&"heavy" if heavy else &"light")
		var announced: bool = false
		var glowed: bool = false
		var froze: float = 0.0
		var shook: float = 0.0
		for i: int in roundi(4.0 / STEP):
			_duel.call("_physics_process", STEP)
			shook = maxf(shook, camera.get("_shake_strength") if sounds.has("RiposteHit") else 0.0)
			if _b.state == _b.attack and _b.attack.riposte:
				hud.call("refresh", _duel)
				_b.view.call("_pose", STEP)
				announced = announced or label.text == "OPPONENT RIPOSTE!"
				var blade: MeshInstance3D = _b.get_node("SwordPivot/Wrist/Blade")
				glowed = glowed or blade.material_override == FighterView.RIPOSTE_GLOW
				froze = maxf(froze, _duel.get("hit_stop_left"))
		_check(sounds.has("Parried"), "riposte mode parries, heavy %s" % heavy)
		_check(announced and glowed, "the counter is announced and glows")
		_check(sounds.has("RiposteSwing") and sounds.has("RiposteHit"), "the counter has sounds")
		_check(froze == _a.tuning.riposte_hit_stop, "a landed riposte freezes longest: %f" % froze)
		_check(shook == tuning.riposte_shake, "a riposte shakes hardest: %f" % shook)

	tuning.ai_riposte_share = riposte_share
	tuning.ai_dodge_share = dodge_share

	# The player's own counter is named differently.
	_fresh()
	_a.riposte_left = tuning.riposte_window
	_a.press(&"light")
	_tick(STEP)
	hud.call("refresh", _duel)
	_check(label.text == "COUNTER!", "your counter is named: " + label.text)

	ai.mode = AiController.Mode.NORMAL
	_duel.disconnect("sound_played", record)


func _test_ai_leaps() -> void:
	var t: Tuning = _a.tuning
	var rate: float = t.ai_leap_rate
	t.ai_leap_rate = 1000.0
	for mode: AiController.Mode in [AiController.Mode.NORMAL, AiController.Mode.LEAP]:
		for away: float in [_b.loadout.reach + 1.0, _b.loadout.reach - 0.5]:
			_fresh()
			_b.position = _a.position + Vector3(0.0, 0.0, -away)
			var ai: AiController = AiController.new(4)
			ai.mode = mode
			var leapt: bool = false
			# Past the first moment, before walking has changed the distance much.
			for frame: int in 6:
				ai.set("_wait", 0.0)
				ai.drive(_b, _a, STEP)
				_b.tick(STEP)
				leapt = leapt or (_b.state == _b.attack and _b.attack.leap)
			var far: bool = away > _b.loadout.reach
			_check(leapt == far, "mode %d leaps from %.1f m: %s" % [mode, away, leapt])
	t.ai_leap_rate = rate


func _test_shield_parry_rate() -> void:
	(_duel.get("ai") as AiController).mode = AiController.Mode.NORMAL
	_duel.call("toggle_loadout", _b)
	_check(_b.loadout.has_shield, "testing the shield")
	_a.tuning.ai_defend_chance = 1.0
	# A slow reaction puts a plain block inside the shield's parry window.
	_a.tuning.ai_reaction = 0.3
	# Far enough that the AI walks in and reacts late.
	var results: Dictionary = _swing_at_ai(AiController.new(3), -1.45)
	var parries: int = results.get(&"parried", 0)
	var blocks: int = results.get(&"blocked", 0)
	_check(parries > 5 and blocks > parries, "shield opponent parries only some: %s" % results)


## Outcomes of 100 light swings against the AI standing at `distance_z`.
func _swing_at_ai(defender: AiController, distance_z: float) -> Dictionary:
	var results: Dictionary = {}
	for i: int in 100:
		_fresh()
		_b.position.z = distance_z
		_a.press(&"light")
		for frame: int in roundi(1.0 / STEP):
			defender.drive(_b, _a, STEP)
			_a.tick(STEP)
			_b.tick(STEP)
			if _a.can_hit(_b):
				var result: StringName = _b.receive_hit(_a, false)
				results[result] = results.get(result, 0) + 1
				_a.attack.has_hit = result != &"dodged"
				break
	return results


func _test_against_a_jump() -> void:
	var t: Tuning = _a.tuning
	var sword: Loadout = _b.loadout
	var defend: float = t.ai_defend_chance
	var rate: float = t.ai_attack_rate
	for theirs: Loadout in [sword, load("res://fighter/loadouts/sword_shield.tres") as Loadout]:
		_b.loadout = theirs
		var who: String = "with a shield" if theirs.has_shield else "with a sword"
		_fresh()
		_a.press(&"jump")
		_tick(STEP)
		var ai: AiController = AiController.new(9)
		var swung: bool = false
		var hit: bool = false
		# Keen to attack once it has had time to see the jump.
		while _a.state == _a.jump:
			t.ai_attack_rate = 1000.0 if _a.jump.time > t.ai_reaction + STEP * 2.0 else 0.0
			ai.set("_wait", 0.0)
			ai.drive(_b, _a, STEP)
			_a.tick(STEP)
			_b.tick(STEP)
			swung = swung or _b.state == _b.attack
		_check(not swung, "leaves a jump without an attack alone " + who)

		# The leap hits nothing. No defending, so only the opening can make it swing.
		t.ai_defend_chance = 0.0
		t.ai_attack_rate = 0.0
		_fresh()
		_leap(_a)
		ai = AiController.new(9)
		hit = false
		while _a.state == _a.attack:
			ai.drive(_b, _a, STEP)
			_a.tick(STEP)
			_b.tick(STEP)
			hit = hit or _b.can_hit(_a)
		_check(hit, "punishes a missed leap " + who)

		# Keen to attack, but it has seen the leap.
		_fresh()
		_a.press(&"jump")
		_tick(STEP)
		_a.press(&"light")
		_tick(STEP)
		ai = AiController.new(9)
		while _a.attack.phase() != AttackState.Phase.RECOVERY:
			t.ai_attack_rate = 1000.0 if _a.attack.time > t.ai_reaction + STEP * 2.0 else 0.0
			ai.set("_wait", 0.0)
			ai.drive(_b, _a, STEP)
			_a.tick(STEP)
			_b.tick(STEP)
			_check(_b.state != _b.attack, "does not swing into a leap it has seen")
		t.ai_defend_chance = defend
		t.ai_attack_rate = rate
	_b.loadout = sword


func _test_held_modes() -> void:
	for held: AiController.Mode in [AiController.Mode.EXHAUSTED, AiController.Mode.GUARD_BROKEN]:
		_fresh()
		var ai: AiController = AiController.new(3)
		ai.mode = held
		var state: FighterState = _b.exhausted
		if held == AiController.Mode.GUARD_BROKEN:
			state = _b.stagger
		for hit: int in 2:
			for i: int in roundi(4.0 / STEP):
				ai.drive(_b, _a, STEP)
				_b.tick(STEP)
			_check(_b.state == state, "practice mode %d holds, round %d" % [held, hit])
			_b.receive_hit(_a, false)
			for i: int in roundi(0.5 / STEP):
				ai.drive(_b, _a, STEP)
				_b.tick(STEP)
			_check(_b.state == _b.idle, "a hit releases it, mode %d" % held)


func _test_ai_charge() -> void:
	var t: Tuning = _b.tuning
	var shares: Array[float] = [t.ai_charge_share, t.ai_attack_rate]
	t.ai_charge_share = 1.0
	t.ai_attack_rate = 1000.0
	_fresh()
	var ai: AiController = AiController.new(3)
	ai.mode = AiController.Mode.HEAVY_ONLY
	var charged: bool = false
	for i: int in roundi(4.0 / STEP):
		ai.drive(_b, _a, STEP)
		_b.tick(STEP)
		charged = charged or _b.attack.charging
	_check(charged, "the opponent charges")
	# Cut off mid-hold, the plan to hold must not reach the next swing.
	while not _b.attack.charging:
		ai.drive(_b, _a, STEP)
		_b.tick(STEP)
	_b.change(_b.idle)
	ai.mode = AiController.Mode.IDLE
	ai.drive(_b, _a, STEP)
	_check(not _b.heavy_held, "a cut off charge is forgotten")
	t.ai_charge_share = shares[0]
	t.ai_attack_rate = shares[1]


func _test_avoidant() -> void:
	_fresh()
	var ai: AiController = AiController.new(3)
	ai.mode = AiController.Mode.AVOIDANT
	ai.drive(_b, _a, STEP)
	_check(_b.move_dir.dot(_b.position - _a.position) > 0.0, "it moves away")
	_check(_b.buffered == &"", "and never attacks")
	_b.position = Vector3(0.0, 0.0, -8.5)
	ai.drive(_b, _a, STEP)
	_check(absf(_b.move_dir.x) > 0.8 and _b.move_dir.z > 0.0, "at the wall it goes round")
