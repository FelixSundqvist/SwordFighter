extends Node3D
## Runs a duel: drives both fighters, resolves hits, counts rounds. First to 2 wins.

signal sound_played(sound: String)
## Every outcome of a swing reaching its target; a dodge repeats each tick it lasts.
signal blow_resolved(attacker: Fighter, result: StringName)

const WINS_NEEDED: int = 2
const SPAWN: Vector3 = Vector3(0.0, 0.0, 3.0)
const AI_SEED: int = 1
## Range for --distance: fighters apart, and both inside the 20 m arena.
const MIN_DISTANCE: float = 1.0
const MAX_DISTANCE: float = 19.0
const KATANA: Loadout = preload("res://fighter/loadouts/katana.tres")
const SHIELD: Loadout = preload("res://fighter/loadouts/sword_shield.tres")
const GREATSWORD: Loadout = preload("res://fighter/loadouts/greatsword.tres")
## Every weapon by its start option, in the order keys 5 and 6 step through them.
const LOADOUTS: Dictionary[String, Loadout] = {
	"katana": KATANA, "shield": SHIELD, "greatsword": GREATSWORD
}

var wins: Array[int] = [0, 0]
var round_over_for: float = -1.0
var paused: bool = false
var step_once: bool = false
var hit_stop_left: float = 0.0
var ai: AiController = AiController.new(AI_SEED)
## Set to let the computer play the player's fighter too (tools/balance.gd).
var player_ai: AiController
## Where the player starts each round; the opponent starts opposite.
var spawn: Vector3 = SPAWN

## One each, so two landings do not take each other's dust.
var _dust: Dictionary[Fighter, Dust] = {}
## Sparks off the back of someone released, at the same moment as the ring.
var _back: Clash = Clash.new()
var _spectator: DebugCamera = DebugCamera.new()
var _marks: int = 0
var _note: MarkNote = MarkNote.new()
## The fight holds still while a note is typed, then goes on as it was.
var _paused_before_note: bool = false

@onready var player: Fighter = $Player
@onready var enemy: Fighter = $Enemy
@onready var camera: DuelCamera = $Camera
@onready var clash: Clash = $Clash
@onready var hud: Hud = $Hud
@onready var panel: TuningPanel = $TuningPanel


func _ready() -> void:
	for fighter: Fighter in [player, enemy]:
		_dust[fighter] = Dust.new()
		add_child(_dust[fighter])
	add_child(_back)
	add_child(_note)
	add_child(_spectator)
	_spectator.setup(player, enemy, camera)
	_note.closed.connect(func() -> void: paused = _paused_before_note)
	player.opponent = enemy
	enemy.opponent = player
	player.view.label_height = 0.5
	var tunable: Array[Resource] = [player.tuning]
	tunable.append_array(LOADOUTS.values())
	panel.build(tunable)
	for problem: String in apply_options(OS.get_cmdline_user_args()):
		push_error(problem)
	_new_round()
	camera.follow(player, enemy, 1.0)


func _new_round() -> void:
	round_over_for = -1.0
	hit_stop_left = 0.0
	player.reset(spawn)
	enemy.reset(-spawn)
	hud.message = ""
	_log_mode("New round, opponent mode")


## So a playtest log explains how the opponent behaved.
func _log_mode(what: String) -> void:
	var mode: String = AiController.Mode.keys()[ai.mode]
	print("[%.2f] %s: %s" % [player.clock, what, mode.to_lower()])


## Applies start options such as --opponent=riposte and returns what was wrong with them.
## A bad setting is left as it was. Arguments without "--" belong to someone else.
func apply_options(args: PackedStringArray) -> PackedStringArray:
	var problems: PackedStringArray = []
	var modes: Array = AiController.Mode.keys().map(func(k: String) -> String: return k.to_lower())
	for arg: String in args:
		if not arg.begins_with("--"):
			continue
		var option: String = arg.get_slice("=", 0)
		var value: String = arg.trim_prefix(option).trim_prefix("=")
		var accepted: String = ""
		match option:
			"--opponent":
				if value in modes:
					ai.mode = modes.find(value) as AiController.Mode
				else:
					accepted = ", ".join(modes)
			"--you", "--them":
				if value in LOADOUTS:
					(player if option == "--you" else enemy).loadout = LOADOUTS[value]
				else:
					accepted = ", ".join(LOADOUTS.keys())
			"--nodie":
				if value == "":
					player.immortal = true
					enemy.immortal = true
				else:
					accepted = "no value"
			"--tune":
				if panel.open(value):
					_update_mouse()
				else:
					accepted = "the start of a category title, such as impact"
			"--distance":
				var metres: float = value.to_float()
				if value.is_valid_float() and metres >= MIN_DISTANCE and metres <= MAX_DISTANCE:
					spawn = Vector3(0.0, 0.0, metres / 2.0)
				else:
					accepted = "a number from %.0f to %.0f" % [MIN_DISTANCE, MAX_DISTANCE]
			"--seed":
				if value.is_valid_int():
					ai.rng.seed = value.to_int()
				else:
					accepted = "a whole number"
			_:
				var known: String = "--opponent, --you, --them, --distance, --seed, --tune or --nodie"
				problems.append("unknown option %s, expected %s" % [arg, known])
		if accepted != "":
			problems.append("bad %s, expected %s" % [arg, accepted])
	return problems


func restart() -> void:
	wins = [0, 0]
	_new_round()


## Steps to the next weapon setup and restarts, so nobody changes mid-swing.
func toggle_loadout(fighter: Fighter) -> void:
	var cycle: Array = LOADOUTS.values()
	fighter.loadout = cycle[(cycle.find(fighter.loadout) + 1) % cycle.size()]
	restart()


func _physics_process(delta: float) -> void:
	# Read input even while paused, so a press is kept for the next step.
	# Keys typed into a note are not fight commands.
	if _spectator.flying():
		player.move_dir = Vector3.ZERO
		player.block_held = false
		player.heavy_held = false
	elif player_ai == null and not _note.visible:
		# Movement follows whichever camera is being looked through.
		var yaw: float = _spectator.global_rotation.y if _spectator.active() else camera.yaw
		PlayerInput.drive(player, yaw)
	if paused and not step_once:
		return
	step_once = false
	# Input above is still read, so a press during the freeze is kept.
	if hit_stop_left > 0.0:
		hit_stop_left -= delta
		_take_off(delta)
		return
	if player_ai != null:
		player_ai.drive(player, enemy, delta)
	ai.drive(enemy, player, delta)
	player.tick(delta)
	enemy.tick(delta)
	for fighter: Fighter in [player, enemy]:
		_swoosh(fighter, delta)
		_charge_cue(fighter, delta)
		_raise_dust(fighter, delta)
	_resolve_hits()
	_check_round(delta)
	camera.follow(player, enemy, delta)


## The loser gathers speed through the final freeze: standing still and then flying looked jerky.
func _take_off(delta: float) -> void:
	var t: Tuning = player.tuning
	var through: float = clampf(1.0 - hit_stop_left / maxf(delta, t.final_hit_stop), 0.0, 1.0)
	for fighter: Fighter in [player, enemy]:
		if fighter.state == fighter.dead:
			fighter.tick(delta * pow(through, 3.0))
			camera.follow(player, enemy, delta)


## The sounds of moving: a swing about to land, a dodge or jump setting off.
func _swoosh(fighter: Fighter, delta: float) -> void:
	if fighter.state == fighter.dodge and _passed(fighter.dodge.time, delta * 0.5, delta):
		_play("Dodge", fighter.loadout)
	elif fighter.state == fighter.jump and _passed(fighter.jump.time, delta * 0.5, delta):
		_play("Jump", fighter.loadout)
	if fighter.state != fighter.attack:
		return
	var at: float = maxf(0.0, fighter.attack.windup() - player.tuning.swoosh_lead)
	if fighter.attack.time > at and fighter.attack.time - delta <= at:
		var heavy: bool = fighter.attack.heavy or fighter.attack.leap
		var swing: String = "HeavySwing" if heavy else "Swing"
		var played: String = "RiposteSwing" if fighter.attack.riposte else swing
		_play(played, fighter.loadout, _weight(fighter.attack))


## Dust as weight comes down: a landing, a heavy step, giving out, the loser hitting the floor.
func _raise_dust(fighter: Fighter, delta: float) -> void:
	var t: Tuning = fighter.tuning
	var attack: AttackState = fighter.attack
	var at: Vector3 = fighter.position
	var strength: float = 0.0
	if fighter.state == attack and _passed(attack.time, attack.windup(), delta):
		if attack.leap:
			strength = 1.0
		elif attack.heavy and attack.stepped:
			strength = t.small_dust_scale
			# Off the front foot.
			at -= fighter.basis.z * 0.5
	elif (
		fighter.state == fighter.jump
		and _passed(fighter.jump.time, fighter.loadout.jump_time, delta)
	):
		strength = t.small_dust_scale
	elif fighter.state == fighter.exhausted and _passed(fighter.exhausted.time, delta * 0.5, delta):
		strength = 1.0
		# Lower for your own, as with the parry bells.
		var drop: String = "ExhaustedYours" if fighter == player else "Exhausted"
		_play(drop, fighter.loadout)
	elif fighter.state == fighter.dead and _passed(fighter.dead.time, t.thrown_time, delta):
		strength = 1.0
	if strength > 0.0:
		_dust[fighter].puff(t, at, strength)


## A release is felt on the one released: they flash, spray sparks behind and skid up dust.
func _on_the_body(target: Fighter, seconds: float) -> void:
	var t: Tuning = target.tuning
	var away: Vector3 = (target.position - target.opponent.position).normalized()
	var back: Vector3 = target.position + away * 0.4 + Vector3.UP * 1.2
	target.flash_left = seconds
	_play("Release", target.opponent.loadout)
	_back.through(t, back, away + Vector3.UP * 0.4, t.release_color, t.release_spray_scale)
	_dust[target].puff(t, target.position, 1.0)


## True on the one step that takes `time` to `mark`.
func _passed(time: float, mark: float, delta: float) -> bool:
	return time >= mark and time - delta < mark


## Rings and sparks at the blade the moment a charge is full.
func _charge_cue(fighter: Fighter, delta: float) -> void:
	var attack: AttackState = fighter.attack
	var full: float = fighter.loadout.charge_full_time
	if fighter.state != attack or not attack.charging:
		return
	if attack.charge >= full and attack.charge - delta < full:
		var blade: Node3D = fighter.get_node("SwordPivot/Wrist/Blade")
		clash.flare(
			fighter.tuning, blade.global_position, Vector3.UP, fighter.tuning.charge_color, 0.6
		)
		_play("ChargeFull", fighter.loadout)


## How big a blow sounds, 0 to 1: a heavy is most of the way, a full charge all of it.
func _weight(attack: AttackState) -> float:
	if attack.leap:
		return 1.0
	return 0.6 + 0.4 * attack.power() if attack.heavy else 0.0


## A `weight` from 0 to 1 makes a swing or contact quieter and higher, or louder and deeper.
## Below 0, the sound is played as it is.
## `of` is whose weapon is heard: its own sound, if it has one, replaces the default.
func _play(sound: String, of: Loadout, weight: float = -1.0) -> void:
	# Looked up before the headless skip, so a renamed player fails the checks too.
	var player_node: AudioStreamPlayer = $Audio.get_node(sound)
	var own: AudioStream = of.sounds.get(sound)
	if own != null:
		# A player of its own, as changing a player's stream cuts off what it is playing.
		var key: String = "%s_%d" % [sound, own.get_instance_id()]
		if not $Audio.has_node(key):
			var copy: AudioStreamPlayer = player_node.duplicate()
			copy.name = key
			copy.stream = own
			$Audio.add_child(copy)
		player_node = $Audio.get_node(key)
	_mix(player_node, sound, weight)
	sound_played.emit(sound)
	# Headless checks have no ears, and Godot reports sounds cut off at quit as leaks.
	if DisplayServer.get_name() != "headless":
		player_node.play()


## Sets level, pitch and echo at each play, so the tuning menu takes effect at once.
func _mix(node: AudioStreamPlayer, sound: String, weight: float) -> void:
	var t: Tuning = player.tuning
	# "Yours" and "Theirs" are the same sound, at another pitch.
	var key: String = "volume_" + sound.trim_suffix("Yours").trim_suffix("Theirs").to_snake_case()
	var level: Variant = t.get(key)
	if level == null:
		push_error("No %s in the tuning" % key)
		return
	node.volume_db = linear_to_db(level)
	if weight >= 0.0:
		# The pitch it was made with, so weighing it does not add up over plays.
		if not node.has_meta(&"pitch"):
			node.set_meta(&"pitch", node.pitch_scale)
		node.volume_db -= t.sound_weight_db * (1.0 - weight)
		# Never down to 0, which the sliders would otherwise allow and Godot rejects.
		var lower: float = maxf(0.1, 1.0 - t.sound_weight_pitch * weight)
		node.pitch_scale = node.get_meta(&"pitch") * lower
	var bus: int = AudioServer.get_bus_index(node.bus)
	AudioServer.set_bus_volume_db(bus, linear_to_db(t.volume_all))
	var echo: AudioEffectReverb = AudioServer.get_bus_effect(bus, 0)
	echo.wet = t.echo_amount
	echo.room_size = t.echo_size
	echo.damping = t.echo_damping


## Both swings are collected before either lands, so neither side gets priority.
func _resolve_hits() -> void:
	var swings: Array[Array] = []
	for attacker: Fighter in [player, enemy]:
		if attacker.can_hit(attacker.opponent):
			swings.append([attacker, attacker.attack.heavy])
	for swing: Array in swings:
		var attacker: Fighter = swing[0]
		var health: float = attacker.opponent.health
		var result: StringName = attacker.opponent.receive_hit(attacker, swing[1])
		_show_result(attacker, result, health - attacker.opponent.health)
		blow_resolved.emit(attacker, result)
		if result != &"dodged":
			attacker.attack.has_hit = true
			if result != &"ignored":
				# A blow on a guard sounds like the guard, a blow on the body like the weapon.
				var struck: bool = result in [&"blocked", &"parried"]
				var heard: Loadout = attacker.opponent.loadout if struck else attacker.loadout
				_play(String(result).to_pascal_case(), heard, _weight(attacker.attack))
				# Either side's parry rings; lower when it is the player who is open.
				if result == &"parried":
					var bell: String = "Riposte" if attacker == enemy else "RiposteTheirs"
					_play(bell, attacker.opponent.loadout)
				if attacker.attack.riposte:
					_play("RiposteHit", attacker.loadout)
				_impact(attacker, swing[1], result)
				var reeling: bool = attacker.opponent.state == attacker.opponent.stagger
				# A release has its own sound, and a parry its bell.
				if reeling and result != &"parried" and not attacker.attack.released:
					_play("Stagger", attacker.opponent.loadout, _weight(attacker.attack))
			var note: String = " while open" if attacker.attack.opened else ""
			print("%s -> %s: %s%s" % [attacker.name, attacker.opponent.name, result, note])


func _show_result(attacker: Fighter, result: StringName, damage: float) -> void:
	var target: Fighter = attacker.opponent
	match result:
		&"hit":
			var open: String = "OPEN! " if attacker.attack.opened else ""
			if attacker.attack.punished:
				open = "PUNISH! "
			if attacker.attack.charge > 0.0:
				open += "CHARGED "
			target.show_event("%s-%.0f" % [open, damage], Color.RED)
		&"blocked":
			target.show_event("BLOCKED -%.0f" % damage, Color.LIGHT_GRAY)
		&"guard_break":
			target.show_event("GUARD BROKEN -%.0f" % damage, Color.RED)
		&"parried":
			target.show_event("PARRY!", Color.GOLD)
		&"dodged":
			target.show_event("DODGED", Color.CYAN)


## How hard a landed blow is felt.
func _impact(attacker: Fighter, heavy: bool, result: StringName) -> void:
	var t: Tuning = player.tuning
	var target: Fighter = attacker.opponent
	var riposte: bool = attacker.attack.riposte
	var big: bool = heavy or result == &"guard_break" or attacker.attack.opened
	var final: bool = target.state == target.dead
	var punished: bool = attacker.attack.punished
	var light_block: bool = result == &"blocked" and not big
	var released: bool = attacker.attack.released
	big = big or punished or released
	var heavy_landed: bool = heavy and result == &"hit"
	var freeze: float = t.heavy_hit_stop if big else t.hit_stop
	if heavy_landed:
		freeze = t.heavy_landed_hit_stop
	if light_block:
		freeze = t.block_hit_stop
	elif punished or released:
		freeze = t.punish_hit_stop
	if final:
		freeze = t.final_hit_stop
	elif riposte:
		freeze = t.riposte_hit_stop
	elif result == &"parried":
		freeze = t.parry_hit_stop
	var charged: bool = attacker.attack.power() >= 1.0 and result != &"parried"
	if charged and not final:
		freeze = maxf(freeze, t.riposte_hit_stop)
	# The longer freeze wins when both blades land at once.
	hit_stop_left = maxf(hit_stop_left, freeze)
	if result == &"parried":
		attacker.recoil.start(attacker, t.parry_recoil, t.heavy_recoil_time)
		clash.burst(attacker, t.parry_color, 1.0, Clash.Shape.RING)
	elif result == &"blocked":
		var jolt: float = t.heavy_recoil if big else t.block_recoil
		target.recoil.start(target, jolt, t.recoil_time)
		clash.hit(attacker, t.block_color, t.block_spark_scale, t.flash_time, Clash.Shape.PUFF)
	elif big or riposte or final:
		var knock: float = t.heavy_landed_recoil if heavy_landed else t.heavy_recoil
		target.recoil.start(target, knock, t.heavy_recoil_time)
	else:
		target.recoil.start(target, t.recoil, t.recoil_time)
	if released:
		var linger: float = t.final_flash_time if final else t.flash_time
		clash.hit(attacker, t.release_color, t.release_ring_scale, linger, Clash.Shape.RING)
		_on_the_body(target, freeze)
	elif result == &"guard_break":
		clash.hit(attacker, t.block_color, 1.0, t.flash_time, Clash.Shape.PUFF)
	elif result == &"hit":
		var size: float = t.heavy_hit_scale if big else t.light_hit_scale
		var tint: Color = t.counter_color if riposte else t.hit_color
		if riposte or charged or final:
			size = 1.0
		var seconds: float = t.final_flash_time if final else t.flash_time
		# A heavy strike opens a ring like a parry's, smaller and in the hit's colour.
		var shape: Clash.Shape = Clash.Shape.RING if heavy else Clash.Shape.SPRAY
		clash.hit(attacker, tint, size, seconds, shape)
	if riposte or charged:
		camera.shake(t.riposte_shake, t.shake_time)
	elif result == &"parried":
		camera.shake(t.parry_shake, t.shake_time)
	elif big:
		camera.shake(t.heavy_shake, t.shake_time)
	elif light_block:
		camera.shake(t.block_shake, t.shake_time)


func _check_round(delta: float) -> void:
	if round_over_for >= 0.0:
		round_over_for += delta
		if wins.max() < WINS_NEEDED and round_over_for >= player.tuning.round_pause:
			_new_round()
		return
	var player_down: bool = player.state == player.dead
	var enemy_down: bool = enemy.state == enemy.dead
	if not player_down and not enemy_down:
		return
	round_over_for = 0.0
	if player_down and enemy_down:
		hud.message = "Draw, replaying the round"
		return
	var winner: int = 1 if player_down else 0
	wins[winner] += 1
	var who: String = "You" if winner == 0 else "Opponent"
	if wins[winner] >= WINS_NEEDED:
		hud.message = "%s won the duel. R to restart" % who
	else:
		hud.message = "%s won the round" % who


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		restart()
	elif event.is_action_pressed("toggle_lock") and not _spectator.flying():
		player.locked_on = not player.locked_on
		_update_mouse()
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed():
		# Takes the mouse back for the free camera after Escape.
		_update_mouse()
	elif not OS.is_debug_build():
		return
	elif event.is_action_pressed("debug_overlay"):
		hud.show_debug = not hud.show_debug
	elif event.is_action_pressed("debug_hitboxes"):
		player.show_hitbox = not player.show_hitbox
		enemy.show_hitbox = player.show_hitbox
	elif event.is_action_pressed("debug_tuning"):
		panel.visible = not panel.visible
		_update_mouse()
	elif event.is_action_pressed("debug_loadout_player"):
		toggle_loadout(player)
	elif event.is_action_pressed("debug_loadout_enemy"):
		toggle_loadout(enemy)
	elif event.is_action_pressed("debug_immortal"):
		player.immortal = not player.immortal
		enemy.immortal = player.immortal
		print("No dying: %s" % ("on" if player.immortal else "off"))
	elif event.is_action_pressed("debug_opponent"):
		ai.mode = ((ai.mode + 1) % AiController.Mode.size()) as AiController.Mode
		_log_mode("Opponent mode changed")
	elif event.is_action_pressed("debug_pause"):
		paused = not paused
	elif event.is_action_pressed("debug_step"):
		step_once = paused
	elif event.is_action_pressed("debug_slowmo"):
		Engine.time_scale = 0.25 if Engine.time_scale == 1.0 else 1.0
	elif event.is_action_pressed("debug_mark"):
		_mark()
	elif event.is_action_pressed("debug_camera"):
		_spectator.next_view()
		_update_mouse()


## For when something feels wrong mid-fight: stops the fight and asks what it was.
func _mark() -> void:
	_marks += 1
	player.show_event("MARK %d" % _marks, Color.WHITE)
	var mode: String = (AiController.Mode.keys()[ai.mode] as String).to_lower()
	var options: String = " ".join(OS.get_cmdline_user_args())
	var values: Array = [_marks, player.clock, mode, player.state_name(), enemy.state_name()]
	_paused_before_note = paused
	paused = true
	_note.open("MARK %d at %.2f, %s, you %s, them %s" % values + " [%s]" % options)


func _update_mouse() -> void:
	var looking: bool = not player.locked_on or _spectator.active()
	var capture: bool = looking and not panel.visible
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	hud.refresh(self)
