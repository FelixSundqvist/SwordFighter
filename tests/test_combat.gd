extends SceneTree
## Headless checks for combat and round rules. Run through tools/check.sh.

const STEP: float = 1.0 / 60.0

var _failures: int = 0
var _duel: Node
var _a: Fighter
var _b: Fighter


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAILED: " + what)


func _fresh() -> void:
	_duel.call("restart")
	_a.position = Vector3(0.0, 0.0, 0.7)
	_b.position = Vector3(0.0, 0.0, -0.7)


func _tick(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_a.tick(STEP)
		_b.tick(STEP)


func _guard(who: Fighter) -> void:
	who.press(&"block")
	who.block_held = true


## Puts `who` into the active part of a swing.
func _swing(who: Fighter, heavy: bool = false) -> void:
	who.press(&"heavy" if heavy else &"light")
	_tick(STEP)
	# One extra frame: summed frame times can fall just short of the wind-up.
	_tick(who.attack.windup() + STEP)


func _run() -> void:
	_duel = (load("res://duel/duel.tscn") as PackedScene).instantiate()
	root.add_child(_duel)
	_duel.set_physics_process(false)
	_a = _duel.get_node("Player")
	_b = _duel.get_node("Enemy")
	var t: Tuning = _a.tuning
	var w: Loadout = _a.loadout

	_fresh()
	_swing(_a)
	_check(_a.can_hit(_b), "active swing reaches an opponent in range")
	_check(_b.receive_hit(_a, false) == &"hit", "unguarded hit")
	_check(_b.health == t.max_health - w.light_damage, "hit damage")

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
		for i: int in 10:
			_duel.call("_physics_process", STEP)
		_check((_duel.get("wins") as Array)[0] == round_number + 1, "round win counted")
		_duel.call("_physics_process", t.round_pause)
		if round_number == 0:
			_check(_b.state == _b.idle, "next round starts")
			_a.position = Vector3(0.0, 0.0, 0.7)
			_b.position = Vector3(0.0, 0.0, -0.7)
	_check(_b.state == _b.dead, "duel stops after two wins")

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

	_duel.call("toggle_loadout", _b)
	_check(_b.loadout.has_shield and not _a.loadout.has_shield, "loadouts switch per fighter")
	_check(_b.loadout.move_speed < _a.loadout.move_speed, "shield is slower")
	_check(_b.loadout.chip_fraction < _a.loadout.chip_fraction, "shield takes less chip")
	_duel.call("toggle_loadout", _b)

	_test_holding_block()
	_test_guard_break_recovery()
	_test_ai_cannot_dodge()
	_test_slider_range()
	_test_snap()
	_test_hit_stop()
	_test_bounce()
	await _test_walls()
	_test_punish()
	_test_negative_slider()
	_test_late_block()
	_test_heavy_impact()
	_test_chain()
	_test_press_after_miss()
	_test_ai_chain()
	_test_riposte()
	_test_blocked_cost()
	_test_riposte_cue()
	_test_riposte_mode()
	_test_parried_dodge()
	_test_tuning_panel()
	_test_stale_bounce()
	for sound: String in [
		"Swing", "Hit", "Blocked", "Parried", "GuardBreak", "Riposte", "RiposteSwing", "RiposteHit"
	]:
		var player: AudioStreamPlayer = _duel.get_node("Audio/" + sound)
		_check((player.stream as AudioStreamRandomizer).streams_count > 0, sound + " has audio")
	_test_chip()
	_test_blocking_rules()
	_test_exhaustion()
	_test_real_hits()
	await _test_paused_input()
	_test_shield_parry_rate()

	_duel.free()
	if _failures == 0:
		print("combat tests ok")
	quit(1 if _failures > 0 else 0)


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


func _test_holding_block() -> void:
	for action: StringName in [&"light", &"dodge"]:
		_fresh()
		_a.block_held = true
		_tick(STEP)
		_a.press(action)
		_tick(2.0)
		_check(_a.state == _a.block and not _a.block.can_parry, "no parry after %s" % action)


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
	_check(_a.state == _a.attack, "the last swing cannot be cancelled away")

	_fresh()
	_a.stamina = 1.0
	_a.press(&"dodge")
	_tick(t.dodge_time + STEP * 2.0)
	_a.receive_hit(_b, false)
	_tick(t.hit_stagger + STEP * 2.0)
	_check(_a.state == _a.exhausted, "being hit does not shorten exhaustion")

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


func _frames(seconds: float) -> void:
	for i: int in ceili(seconds / STEP) + 1:
		_duel.call("_physics_process", STEP)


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
		for frame: int in 60:
			defender.drive(_b, _a, STEP)
			_a.tick(STEP)
			_b.tick(STEP)
			if _a.can_hit(_b):
				var result: StringName = _b.receive_hit(_a, false)
				results[result] = results.get(result, 0) + 1
				_a.attack.has_hit = result != &"dodged"
				break
	return results


func _test_guard_break_recovery() -> void:
	var t: Tuning = _a.tuning
	_fresh()
	_b.block_held = true
	_tick(STEP)
	_b.stamina = 1.0
	_b.receive_hit(_a, false)
	_tick(t.guard_break_stagger + 0.5)
	_check(_b.state == _b.block and _b.stamina > 5.0, "can block again after a guard break")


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
	for frame: int in 30:
		defender.drive(_b, _a, STEP)
		_a.tick(STEP)
		_b.tick(STEP)
	_check(_b.state == _b.block, "blocks when it cannot dodge")
	t.ai_dodge_share = share
	t.ai_parry_chance = chance
	t.ai_defend_chance = defend


func _test_slider_range() -> void:
	var loadout: Loadout = Loadout.new()
	loadout.move_speed = 0.2
	var panel: TuningPanel = TuningPanel.new()
	root.add_child(panel)
	panel.build([loadout] as Array[Resource])
	var sliders: Array[Node] = panel.find_children("*", "HSlider", true, false)
	_check((sliders[0] as HSlider).max_value >= 4.5, "a low saved value keeps the slider range")
	panel.free()


## Degrees the blade moves over the `span` seconds that end at `time`.
func _blade_travel(time: float, span: float) -> float:
	return _blade_angle(time) - _blade_angle(time - span)


## Where the blade points: the hand's angle plus the wrist's whip.
func _blade_angle(time: float) -> float:
	_a.attack.time = time
	return (_a.call("_swing_pose") as Vector2).x + (_a.call("_whip") as float)


func _test_snap() -> void:
	_fresh()
	_a.press(&"light")
	_tick(STEP)
	var w: Loadout = _a.loadout
	var hit: float = w.light_windup
	var span: float = 0.02
	var early: float = _blade_travel(hit - w.swing_time * 0.5, span)
	var into: float = _blade_travel(hit, span)
	var after: float = _blade_travel(hit + span, span)
	_check(into > early * 2.0, "the blade snaps into the hit")
	_check(after > into, "the blade is fastest after the hit")
	_a.attack.time = hit
	_check(
		absf((_a.call("_swing_pose") as Vector2).x) < 1.0, "the hit lands as the blade is in front"
	)

	# Choppiness is a sudden change of speed from one frame to the next.
	var worst: float = 0.0
	var last: float = 0.0
	var step: float = 1.0 / 120.0
	for i: int in range(1, int((hit + w.light_active + w.light_recovery) / step)):
		var travel: float = _blade_travel(i * step, step)
		worst = maxf(worst, absf(travel - last))
		last = travel
	_check(worst < 6.0, "blade speed changes gradually, worst step %.1f degrees" % worst)


func _test_hit_stop() -> void:
	(_duel.get("ai") as AiController).mode = AiController.Mode.IDLE
	_fresh()
	_a.press(&"light")
	for i: int in 60:
		_duel.call("_physics_process", STEP)
		if _b.health < _b.tuning.max_health:
			break
	var frozen_at: float = _a.attack.time
	_duel.call("_physics_process", STEP)
	_check(_a.attack.time == frozen_at, "a landed blow freezes both fighters")
	_frames(_a.tuning.hit_stop)
	_check(_a.attack.time > frozen_at, "the freeze ends")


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
		for frame: int in 300:
			await physics_frame
			_a.move_dir = heading
			_a.tick(STEP)
		var far: float = _a.position.length()
		_check(far > 9.0 and far < 10.9, "wall holds at heading %d, reached %.2f" % [i, far])
	_a.locked_on = true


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


func _test_negative_slider() -> void:
	# The first such slider belongs to the sword-only loadout.
	var sword: Loadout = load("res://fighter/loadouts/sword_only.tres")
	var shown: float = INF
	for label: Label in _duel.get_node("TuningPanel").find_children("*", "Label", true, false):
		if label.text.begins_with("windup_ease"):
			shown = (label.get_parent().get_child(label.get_index() + 1) as HSlider).value
			break
	_check(is_equal_approx(shown, sword.windup_ease), "a slider shows a negative value")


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


func _test_heavy_impact() -> void:
	var camera: DuelCamera = _duel.get_node("Camera")
	for heavy: bool in [false, true]:
		_fresh()
		camera._process(1.0)
		_swing(_a, heavy)
		_duel.call("_resolve_hits")
		var freeze: float = _a.tuning.heavy_hit_stop if heavy else _a.tuning.hit_stop
		_check(_duel.get("hit_stop_left") == freeze, "heavy %s freezes for %.2f" % [heavy, freeze])
		camera._process(STEP)
		var moved: bool = camera.h_offset != 0.0 or camera.v_offset != 0.0
		_check(moved == heavy, "only a heavy strike moves the picture: %s" % heavy)
		camera._process(1.0)
		_check(camera.h_offset == 0.0 and camera.v_offset == 0.0, "the shake ends")

	# A light swing that breaks a guard counts as big.
	_fresh()
	_b.block_held = true
	_tick(STEP)
	_b.block.can_parry = false
	_swing(_a)
	_b.stamina = 1.0
	_duel.call("_resolve_hits")
	_check(_duel.get("hit_stop_left") == _a.tuning.heavy_hit_stop, "a guard break is big")

	# Heavy and light landing together keep the longer freeze.
	_fresh()
	_a.press(&"heavy")
	_tick(STEP)
	_tick(_a.loadout.heavy_windup - _a.loadout.light_windup)
	_swing(_b)
	_duel.call("_resolve_hits")
	_check(_a.health < _a.tuning.max_health and _b.health < _b.tuning.max_health, "both land")
	_check(_duel.get("hit_stop_left") == _a.tuning.heavy_hit_stop, "the longer freeze wins")


## Ticks until the attacker's current swing is in recovery or has chained.
func _to_recovery() -> void:
	for i: int in 240:
		if _a.state != _a.attack or _a.attack.chained:
			return
		if _a.attack.phase() == AttackState.Phase.RECOVERY:
			return
		_tick(STEP)


## A light press late in a missed swing still starts the next one.
func _test_press_after_miss() -> void:
	_fresh()
	_swing(_a)
	_tick(_a.attack.active() + _a.attack.recovery())
	_a.press(&"light")
	_tick(0.1)
	_check(_a.state == _a.attack and not _a.attack.chained, "a press after a miss is kept")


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
	_a.attack.chained = true
	_a.attack.time = 0.0
	var guard: AiController = AiController.new(3)
	guard.drive(_b, _a, STEP)
	_check(_b.block_held, "the opponent keeps its guard up into a chain")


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
	_check(_a.attack.chained and _a.attack.windup() == w.chain_windup, "a landed swing chains")
	_check(_a.stamina == stamina - w.light_cost, "the second swing costs stamina")
	_check(absf((_a.call("blade_pose") as Vector2).x - blade) < 6.0, "no blade jump into the chain")

	_a.press(&"light")
	_tick(w.chain_windup + STEP)
	_duel.call("_resolve_hits")
	_check(_b.health < before, "the second swing lands")
	stamina = _a.stamina
	# Just past the second swing's active window, where a third would have started.
	while _a.attack.time < w.chain_windup + w.light_active:
		_tick(STEP)
	_tick(STEP)
	_check(_a.stamina == stamina and _a.attack.time > w.chain_windup, "a chain stops at two")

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


## _b parries a swing from _a, and _a's stagger starts.
func _parry() -> void:
	_fresh()
	_swing(_a)
	_guard(_b)
	_tick(STEP)
	_check(_b.receive_hit(_a, false) == &"parried", "set-up parry")
	_b.block_held = false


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
	t.ai_riposte_share = 1.0
	_parry()
	AiController.new(3).drive(_b, _a, STEP)
	_tick(STEP)
	_check(_b.state == _b.attack and _b.attack.riposte, "the opponent ripostes")

	t.ai_riposte_share = 0.0
	_parry()
	var passive: AiController = AiController.new(3)
	for i: int in 12:
		passive.drive(_b, _a, STEP)
		_tick(STEP)
	_check(_b.state != _b.attack, "without the roll the opponent does not counter")
	t.ai_riposte_share = share


func _test_riposte_cue() -> void:
	var hud: Node = _duel.get_node("Hud")
	var label: Label = hud.get("_riposte")
	_fresh()
	hud.call("refresh", _duel)
	_check(not label.visible, "no riposte cue without a parry")
	_a.riposte_left = _a.tuning.riposte_window
	hud.call("refresh", _duel)
	_a.call("_pose", STEP)
	_check(label.visible, "the screen says a riposte is ready")
	var blade: MeshInstance3D = _a.get_node("SwordPivot/Wrist/Blade")
	_check(blade.material_override == Fighter.RIPOSTE_GLOW, "the blade glows")
	_check(blade.scale.x > 1.0, "the blade is thicker")
	var bar: ProgressBar = hud.get("_riposte_bar")
	_a.riposte_left = _a.tuning.riposte_window / 2.0
	hud.call("refresh", _duel)
	_check(bar.visible and absf(bar.ratio - 0.5) < 0.05, "the bar shrinks with the window")
	_a.spend(_a.stamina)
	hud.call("refresh", _duel)
	_a.call("_pose", STEP)
	_check(not label.visible and not bar.visible, "exhaustion withdraws the riposte")
	_check(blade.material_override == null and blade.scale == Vector3.ONE, "the glow clears")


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

	_fresh()
	for i: int in 300:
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
		for i: int in 240:
			_duel.call("_physics_process", STEP)
			shook = maxf(shook, camera.get("_shake_strength") if sounds.has("RiposteHit") else 0.0)
			if _b.state == _b.attack and _b.attack.riposte:
				hud.call("refresh", _duel)
				_b.call("_pose", STEP)
				announced = announced or label.text == "OPPONENT RIPOSTE!"
				var blade: MeshInstance3D = _b.get_node("SwordPivot/Wrist/Blade")
				glowed = glowed or blade.material_override == Fighter.RIPOSTE_GLOW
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


func _test_parried_dodge() -> void:
	var t: Tuning = _a.tuning
	_parry()
	_tick(t.parried_stagger + STEP * 2.0)
	_a.press(&"dodge")
	_tick(STEP)
	_check(_a.state != _a.dodge, "no dodge right after being parried")
	_tick(t.parried_dodge_delay - t.parried_stagger)
	_a.press(&"dodge")
	_tick(STEP)
	_check(_a.state == _a.dodge, "the dodge comes back a moment later")


func _test_tuning_panel() -> void:
	# A throwaway resource, so saving does not touch the game's files.
	var scratch: Tuning = Tuning.new()
	var path: String = "user://tuning_panel_test.tres"
	# A file left by an earlier run must not pass for a fresh save.
	DirAccess.remove_absolute(path)
	scratch.take_over_path(path)
	var panel: TuningPanel = TuningPanel.new()
	root.add_child(panel)
	panel.build([scratch] as Array[Resource])
	var status: Label = panel.get("_status")

	var sliders: Array[Node] = panel.find_children("*", "HSlider", true, false)
	var hidden: int = 0
	for slider: HSlider in sliders:
		if not (slider.get_parent() as Control).visible:
			hidden += 1
	_check(sliders.size() > 0 and hidden == sliders.size(), "every slider is in a closed category")

	_check(
		not panel.find_children("*", "Button", true, false).any(
			func(b: Button) -> bool: return b.text == "+ Resource"
		),
		"no empty engine category"
	)

	var toggle: Button
	var save: Button
	for button: Button in panel.find_children("*", "Button", true, false):
		if button.text == "+ Camera":
			toggle = button
		elif button.text == "Save to files":
			save = button
	toggle.button_pressed = true
	var section: Control = toggle.get_parent().get_child(toggle.get_index() + 1)
	_check(section.visible and toggle.text == "- Camera", "a category opens")
	(section.get_child(1) as HSlider).value = 5.0
	_check(status.text == "Unsaved changes", "a change is flagged: " + status.text)
	save.pressed.emit()
	_check(status.text.begins_with("Saved at "), "saving says so: " + status.text)
	var saved: Tuning = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	_check(saved != null and saved.camera_distance == 5.0, "the file holds the new value")
	panel.free()
