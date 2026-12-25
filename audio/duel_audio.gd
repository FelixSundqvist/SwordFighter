class_name DuelAudio
extends Node
## What a duel sounds like. The players are this node's children, named after the sound.

signal played(sound: String)

## Levels, pitch and echo, read at each play.
var tuning: Tuning


## The sounds of moving: a swing about to land, a dodge or jump setting off.
func swoosh(fighter: Fighter, delta: float) -> void:
	if (
		fighter.state == fighter.dodge
		and FighterState.passed(fighter.dodge.time, delta * 0.5, delta)
	):
		play("Dodge", fighter.loadout)
	elif (
		fighter.state == fighter.jump and FighterState.passed(fighter.jump.time, delta * 0.5, delta)
	):
		play("Jump", fighter.loadout)
	if fighter.state != fighter.attack:
		return
	var at: float = maxf(0.0, fighter.attack.windup() - tuning.swoosh_lead)
	if fighter.attack.time > at and fighter.attack.time - delta <= at:
		var heavy: bool = fighter.attack.heavy or fighter.attack.leap
		var swing: String = "HeavySwing" if heavy else "Swing"
		var played: String = "RiposteSwing" if fighter.attack.riposte else swing
		play(played, fighter.loadout, weight(fighter.attack))


## How big a blow sounds, 0 to 1: a heavy is most of the way, a full charge all of it.
func weight(attack: AttackState) -> float:
	if attack.leap:
		return 1.0
	return 0.6 + 0.4 * attack.power() if attack.heavy else 0.0


## A `weight` from 0 to 1 makes a swing or contact quieter and higher, or louder and deeper.
## Below 0, the sound is played as it is.
## `of` is whose weapon is heard: its own sound, if it has one, replaces the default.
func play(sound: String, of: Loadout, weight: float = -1.0) -> void:
	# Looked up before the headless skip, so a renamed player fails the checks too.
	var player_node: AudioStreamPlayer = get_node(sound)
	var own: AudioStream = of.sounds.get(sound)
	if own != null:
		# A player of its own, as changing a player's stream cuts off what it is playing.
		var key: String = "%s_%d" % [sound, own.get_instance_id()]
		if not has_node(key):
			var copy: AudioStreamPlayer = player_node.duplicate()
			copy.name = key
			copy.stream = own
			add_child(copy)
		player_node = get_node(key)
	_mix(player_node, sound, weight)
	played.emit(sound)
	# Headless checks have no ears, and Godot reports sounds cut off at quit as leaks.
	if DisplayServer.get_name() != "headless":
		player_node.play()


## Sets level, pitch and echo at each play, so the tuning menu takes effect at once.
func _mix(node: AudioStreamPlayer, sound: String, weight: float) -> void:
	var t: Tuning = tuning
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
