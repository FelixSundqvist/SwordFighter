extends SceneTree
## Plays seeded duels between two computer fighters and reports how lopsided they are.
## godot --headless --path . --script res://tools/balance.gd -- [duels] [start options]
## "you" and "them" take the start options' loadouts; --opponent sets how "them" plays.

const DEFAULT_DUELS: int = 200
## Simulated seconds before a round is given up, and its duel with it.
const ROUND_CAP: float = 120.0
## The fighters only collide if every tick is a real physics step, so run those this much faster.
const SPEED: int = 1000
const SIDES: Array[String] = ["you", "them"]
const RESULTS: Array[StringName] = [&"hit", &"blocked", &"parried", &"dodged", &"guard_break"]

var _duel: Node
var _fighters: Array[Fighter] = []
## 1 while "you" is played by the enemy fighter.
var _swap: int = 0
var _dodging: Array[bool] = [false, false]
var _counts: Array[Dictionary] = [{}, {}]
var _stamina: Array[float] = [0.0, 0.0]
var _exhaustions: Array[int] = [0, 0]
var _dodges: Array[int] = [0, 0]
var _live_ticks: int = 0
var _duel_wins: Array[int] = [0, 0]
var _round_wins: Array[int] = [0, 0]
var _slot_wins: Array[int] = [0, 0]
var _draws: int = 0
var _timeouts: int = 0
var _lengths: Array[float] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The duel reads the "--" start options itself.
	var args: Array = Array(OS.get_cmdline_user_args()).filter(
		func(arg: String) -> bool: return not arg.begins_with("--")
	)
	var text: String = args[0] if args.size() > 0 else str(DEFAULT_DUELS)
	if args.size() > 1 or not text.is_valid_int() or text.to_int() <= 0:
		push_error("bad duel count %s, expected one positive whole number" % " ".join(args))
		quit(1)
		return
	var duels: int = text.to_int()

	# The duel prints every hit and state change.
	Engine.print_to_stdout = false
	_duel = (load("res://duel/duel.tscn") as PackedScene).instantiate()
	root.add_child(_duel)
	# Ticked from here only, once per physics step.
	_duel.set_physics_process(false)
	# Again, only to learn whether the duel rejected any.
	if not (
		(_duel.call("apply_options", OS.get_cmdline_user_args()) as PackedStringArray).is_empty()
	):
		quit(1)
		return
	_fighters = [_duel.get_node("Player"), _duel.get_node("Enemy")]
	_duel.connect("blow_resolved", _on_blow)
	var loadouts: Array[Loadout] = [_fighters[0].loadout, _fighters[1].loadout]
	var them: AiController = _duel.get("ai")
	var modes: Array[AiController.Mode] = [AiController.Mode.NORMAL, them.mode]
	var base_seed: int = them.rng.seed

	Engine.physics_ticks_per_second *= SPEED
	Engine.max_physics_steps_per_frame = SPEED
	Engine.time_scale = SPEED
	for i: int in duels:
		# The player's fighter is processed first, so each side gets that place half the time.
		_swap = i % 2
		var ais: Array[AiController] = []
		for side: int in 2:
			var ai: AiController = AiController.new(hash([base_seed, i, side]))
			ai.mode = modes[side]
			ais.append(ai)
			_fighters[side ^ _swap].loadout = loadouts[side]
		_duel.set("player_ai", ais[_swap])
		_duel.set("ai", ais[1 - _swap])
		await _play()
	Engine.print_to_stdout = true

	_report(duels, base_seed, loadouts, modes)
	_duel.free()
	quit()


func _play() -> void:
	# The game's real step: the engine's own delta, after the speed-up cancels out.
	var step: float = float(SPEED) / Engine.physics_ticks_per_second
	_duel.call("restart")
	# restart() makes a new array.
	var wins: Array = _duel.get("wins")
	var ticks: int = 0
	var exhausted: Array[bool] = [false, false]
	var dodging_now: Array[bool] = [false, false]
	_dodging = [false, false]
	while wins.max() < 2:
		await physics_frame
		var live: bool = _duel.get("round_over_for") < 0.0
		var before: Array = wins.duplicate()
		_duel.call("_physics_process", step)
		if not live:
			if _duel.get("round_over_for") < 0.0:
				ticks = 0
				exhausted = [false, false]
				_dodging = [false, false]
			continue
		ticks += 1
		_live_ticks += 1
		for slot: int in 2:
			var fighter: Fighter = _fighters[slot]
			var side: int = slot ^ _swap
			_stamina[side] += fighter.stamina
			if fighter.exhaustion > 0.0 and not exhausted[slot]:
				_exhaustions[side] += 1
			exhausted[slot] = fighter.exhaustion > 0.0
			if fighter.state == fighter.dodge and not dodging_now[slot]:
				_dodges[side] += 1
			dodging_now[slot] = fighter.state == fighter.dodge
			# A dodge counts once, when the swing can no longer connect.
			var attack: AttackState = fighter.attack
			if (
				_dodging[slot]
				and (fighter.state != attack or attack.phase() != AttackState.Phase.ACTIVE)
			):
				_dodging[slot] = false
				_count(1 - side, &"dodged")
		if _duel.get("round_over_for") >= 0.0:
			_lengths.append(ticks * step)
			if wins == before:
				_draws += 1
			else:
				_round_wins[(0 if wins[0] > before[0] else 1) ^ _swap] += 1
		elif ticks * step >= ROUND_CAP:
			_lengths.append(ticks * step)
			_timeouts += 1
			return
	var slot_won: int = 0 if wins[0] > wins[1] else 1
	_slot_wins[slot_won] += 1
	_duel_wins[slot_won ^ _swap] += 1


## Hits and guard breaks count for the attacker; blocks, parries and dodges for the defender.
func _on_blow(attacker: Fighter, result: StringName) -> void:
	var slot: int = _fighters.find(attacker)
	# Seen every tick of the invulnerability, and the swing may still connect after it.
	_dodging[slot] = result == &"dodged"
	if result == &"hit" or result == &"guard_break":
		_count(slot ^ _swap, result)
	elif result == &"blocked" or result == &"parried":
		_count(1 - (slot ^ _swap), result)


func _count(side: int, result: StringName) -> void:
	_counts[side][result] = _counts[side].get(result, 0) + 1


func _report(
	duels: int, base_seed: int, loadouts: Array[Loadout], modes: Array[AiController.Mode]
) -> void:
	for side: int in 2:
		var mode: String = AiController.Mode.keys()[modes[side]]
		print(
			(
				"%-4s = %s, %s AI"
				% [
					SIDES[side],
					loadouts[side].resource_path.get_file().get_basename(),
					mode.to_lower()
				]
			)
		)
	var rounds: int = _lengths.size()
	print(
		(
			"%d duels, %d rounds, base seed %d, sides swapped every other duel"
			% [duels, rounds, base_seed]
		)
	)
	print("duels:  %s, no result %d" % [_rates(_duel_wins), duels - _duel_wins[0] - _duel_wins[1]])
	print("rounds: %s, draws %d, timeouts %d" % [_rates(_round_wins), _draws, _timeouts])
	print(
		(
			"side bias check, duels won from the player's slot / the enemy's: %d / %d"
			% [_slot_wins[0], _slot_wins[1]]
		)
	)
	print("95% intervals; about 400 duels resolve 5 points from even, 2400 resolve 2.")
	_lengths.sort()
	print(
		(
			"round length s: median %.1f, 10th %.1f, 90th %.1f, longest %.1f"
			% [_percentile(0.5), _percentile(0.1), _percentile(0.9), _lengths[-1]]
		)
	)
	print("%-20s %8s %8s" % ["per round", "you", "them"])
	_row("dodge steps", float(_dodges[0]) / rounds, float(_dodges[1]) / rounds)
	_row("average stamina", _stamina[0] / _live_ticks, _stamina[1] / _live_ticks)
	_row("times exhausted", float(_exhaustions[0]) / rounds, float(_exhaustions[1]) / rounds)
	var labels: Array[String] = [
		"hits landed", "blocks", "parries", "saved by i-frames", "guard breaks"
	]
	for i: int in RESULTS.size():
		_row(
			labels[i],
			float(_counts[0].get(RESULTS[i], 0)) / rounds,
			float(_counts[1].get(RESULTS[i], 0)) / rounds
		)


func _row(label: String, you: float, them: float) -> void:
	print("%-20s %8.2f %8.2f" % [label, you, them])


## Win rate of each side among the decided ones, with a Wilson 95% interval for "you".
func _rates(wins: Array[int]) -> String:
	var n: int = wins[0] + wins[1]
	if n == 0:
		return "none decided"
	var p: float = float(wins[0]) / n
	var z: float = 1.96
	var scale: float = 1.0 + z * z / n
	var middle: float = (p + z * z / (2.0 * n)) / scale
	var half: float = z * sqrt(p * (1.0 - p) / n + z * z / (4.0 * n * n)) / scale
	return (
		"you %.1f%% (%d), them %.1f%% (%d), you in %.1f-%.1f%%"
		% [
			100.0 * p,
			wins[0],
			100.0 * (1.0 - p),
			wins[1],
			100.0 * (middle - half),
			100.0 * (middle + half)
		]
	)


func _percentile(share: float) -> float:
	return _lengths[roundi(share * (_lengths.size() - 1))]
