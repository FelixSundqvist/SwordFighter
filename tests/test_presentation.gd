extends "res://tests/duel_test.gd"
## What is seen and heard, and the tuning panel.


func _tests() -> void:
	for sound: String in [
		"Swing",
		"Hit",
		"Blocked",
		"Parried",
		"GuardBreak",
		"Riposte",
		"RiposteTheirs",
		"RiposteSwing",
		"RiposteHit",
		"Exhausted",
		"ExhaustedYours",
		"HeavySwing",
		"Dodge",
		"Jump",
		"Stagger",
		"Release"
	]:
		var player: AudioStreamPlayer = _duel.get_node("Audio/" + sound)
		_check((player.stream as AudioStreamRandomizer).streams_count > 0, sound + " has audio")

	_test_slider_range()
	_test_snap()
	_test_hit_stop()
	_test_negative_slider()
	_test_heavy_impact()
	_test_recoil()
	_test_poses()
	_test_movement_clips()
	_test_dodge_in_place()
	_test_flinch_clips()
	_test_leap_pose()
	_test_creeping_charge()
	_test_edge_leads()
	_test_slanted_cut()
	_test_debug_camera()
	_test_parry_impact()
	_test_hit_effects()
	_test_dust()
	_test_mark()
	_test_note_keys()
	_test_no_dying()
	_test_weapon_sounds()
	_test_weapon_drawing()
	_test_stance()
	_test_final_blow()
	_test_riposte_cue()
	_test_tuning_panel()
	_test_vector_sliders()
	_test_loadout_list()
	_test_loadout_base()
	_test_short_windup_swoosh()
	_test_state_sounds()
	_test_weighted_pitch()


func _test_slider_range() -> void:
	var loadout: Loadout = Loadout.new()
	loadout.move_speed = 0.2
	var panel: TuningPanel = TuningPanel.new()
	root.add_child(panel)
	panel.build([loadout] as Array[Resource])
	var sliders: Array[Node] = panel.find_children("*", "HSlider", true, false)
	_check((sliders[0] as HSlider).max_value >= 4.5, "a low saved value keeps the slider range")
	panel.free()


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
	_check(after > early * 2.0, "the blade carries through the hit")
	_a.attack.time = hit - w.swing_time
	_check((_a.view.swing_pose() as Vector2).x > 0.0, "the first cut winds up on the right")
	_a.attack.time = hit
	_check(
		absf((_a.view.swing_pose() as Vector2).x) < 1.0, "the hit lands as the blade is in front"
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


func _test_stance() -> void:
	_fresh()
	var katana: Loadout = _a.loadout
	_a.loadout = load("res://fighter/loadouts/sword_shield.tres") as Loadout
	var sword: Node3D = _a.get_node("SwordPivot")
	_a.bounce = 1.0
	_a.view._process(1.0)
	_check(sword.position.x > 0.0, "the sword rests on the right, also after a blocked swing")
	_a.press(&"light")
	_tick(STEP)
	_a.attack.time = _a.attack.windup()
	_a.view._process(1.0)
	_check(
		absf(sword.position.x) < 0.01 and absf(sword.rotation_degrees.x) < 0.5,
		"and is back on its line at the hit, so it reaches as far as it looks"
	)
	_a.loadout = katana


func _test_hit_stop() -> void:
	(_duel.get("ai") as AiController).mode = AiController.Mode.IDLE
	_fresh()
	_a.press(&"light")
	for i: int in roundi(1.0 / STEP):
		_duel.call("_physics_process", STEP)
		if _b.health < _b.loadout.max_health:
			break
	var frozen_at: float = _a.attack.time
	_duel.call("_physics_process", STEP)
	_check(_a.attack.time == frozen_at, "a landed blow freezes both fighters")
	_frames(_a.tuning.hit_stop)
	_check(_a.attack.time > frozen_at, "the freeze ends")


func _test_negative_slider() -> void:
	# The first such slider belongs to the katana loadout.
	var sword: Loadout = load("res://fighter/loadouts/katana.tres")
	var shown: float = INF
	for label: Label in _duel.get_node("TuningPanel").find_children("*", "Label", true, false):
		if label.text.begins_with("windup_ease"):
			var head: Node = label.get_parent()
			shown = (head.get_parent().get_child(head.get_index() + 1) as HSlider).value
			break
	_check(is_equal_approx(shown, sword.windup_ease), "a slider shows a negative value")


func _test_heavy_impact() -> void:
	var camera: DuelCamera = _duel.get_node("Camera")
	for heavy: bool in [false, true]:
		_fresh()
		camera._process(1.0)
		_swing(_a, heavy)
		_duel.call("_resolve_hits")
		var freeze: float = _a.tuning.heavy_landed_hit_stop if heavy else _a.tuning.hit_stop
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
	_check(_a.health < _a.loadout.max_health and _b.health < _b.loadout.max_health, "both land")
	_check(_duel.get("hit_stop_left") == _a.tuning.heavy_landed_hit_stop, "the longer freeze wins")


func _test_recoil() -> void:
	var t: Tuning = _a.tuning
	for heavy: bool in [false, true]:
		_fresh()
		_swing(_a, heavy)
		var stood: Vector3 = _b.position
		_duel.call("_resolve_hits")
		var expected: float = t.heavy_landed_recoil if heavy else t.recoil
		_check(_b.recoil.left(_b.clock) == expected, "heavy %s tips the target" % heavy)
		_check(_a.recoil.left(_a.clock) == 0.0, "the one who lands a blow stays steady")
		_tick((t.heavy_recoil_time if heavy else t.recoil_time) + STEP)
		_check(_b.recoil.left(_b.clock) == 0.0, "the target steadies again")
		_check(_b.position.distance_to(stood) < 0.001, "recoil is only drawn")

	_fresh()
	_b.rotation.y += PI
	_b.recoil.start(_b, t.recoil, t.recoil_time)
	_check(_b.recoil.left(_b.clock) == -t.recoil, "struck from behind, it tips forwards")

	_fresh()
	_b.block_held = true
	_tick(STEP)
	_b.block.can_parry = false
	_swing(_a)
	_duel.call("_resolve_hits")
	_check(_b.recoil.left(_b.clock) == _a.tuning.block_recoil, "a block jolts the guard")
	_check((_duel.get_node("Clash") as Clash).emitting, "a block sparks")


func _test_hit_effects() -> void:
	var t: Tuning = _a.tuning
	var clash: Clash = _duel.get_node("Clash")
	var glow: StandardMaterial3D = clash.get("_glow")
	_fresh()
	_swing(_a)
	_duel.call("_resolve_hits")
	_check(glow.albedo_color == t.hit_color, "a hit bursts in its colour")
	_check(glow.no_depth_test, "a hit shows through the body in front of it")
	_check(clash.flatness == 0.0, "a hit sprays")

	_fresh()
	_swing(_a, true)
	_duel.call("_resolve_hits")
	_check(clash.flatness == 1.0 and glow.albedo_color == t.hit_color, "a heavy hit opens a ring")

	_fresh()
	_swing(_a)
	_guard(_b)
	_tick(STEP)
	_duel.call("_resolve_hits")
	_check(clash.flatness == 1.0 and clash.gravity == Vector3.ZERO, "a parry opens a ring")

	_fresh()
	_b.block_held = true
	_tick(STEP)
	_b.block.can_parry = false
	_swing(_a)
	_b.stamina = 1.0
	_duel.call("_resolve_hits")
	_check(glow.albedo_color == t.block_color, "a guard break bursts in the block colour")
	_check(glow.no_depth_test, "a guard's puff shows through the body in front of it")
	_check(clash.flatness > 0.0 and clash.flatness < 1.0, "a guard break puffs")

	_fresh()
	_swing(_a)
	_duel.call("_resolve_hits")
	_check(clash.flatness == 0.0 and clash.spread < 90.0, "a ring or puff does not stick")

	_check((_duel.call("apply_options", ["--tune=impact"]) as PackedStringArray).is_empty(), "tune")
	var panel: TuningPanel = _duel.get_node("TuningPanel")
	_check(panel.visible, "a start option opens the menu")
	panel.visible = false


func _test_mark() -> void:
	_fresh()
	var press: InputEventAction = InputEventAction.new()
	press.action = "debug_mark"
	press.pressed = true
	var note: MarkNote = _duel.get("_note")
	var path: String = note.path
	note.path = "user://test_marks.txt"
	_duel.call("_unhandled_input", press)
	_check(_duel.get("_marks") == 1, "the mark key marks")
	_check(note.visible and _duel.get("paused"), "the fight waits for the note")
	(note.get("_edit") as LineEdit).text_submitted.emit("dodge felt late")
	_check(not note.visible and not _duel.get("paused"), "the fight goes on")
	var saved: String = FileAccess.get_file_as_string(note.path)
	_check(saved.contains("MARK 1") and saved.contains("dodge felt late"), "saved: " + saved)
	DirAccess.remove_absolute(note.path)
	note.path = path


## A weapon is told apart by sight: a thicker blade and a wider drawn swing.
## Each key belongs to one of the two boxes only.
func _test_note_keys() -> void:
	for pair: Array in [[KEY_M, "debug_mark"], [KEY_N, "debug_note"]]:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = pair[0]
		key.pressed = true
		for action: String in ["debug_mark", "debug_note"]:
			_check(key.is_action(action) == (action == pair[1]), "%s and %s" % [pair[1], action])


func _test_weapon_drawing() -> void:
	var sword: Loadout = _a.loadout
	var seen: Array[Vector2] = []
	for loadout: Loadout in [sword, _duel.get("GREATSWORD") as Loadout]:
		_a.loadout = loadout
		_fresh()
		_a.press(&"heavy")
		_tick(loadout.heavy_windup - loadout.swing_time)
		_a.view.call("_process", 0.0)
		var blade: MeshInstance3D = _a.get_node("SwordPivot/Wrist/Blade")
		seen.append(Vector2(blade.scale.x, absf(_a.view.blade_pose().x)))
	_check(seen[1].x > seen[0].x and seen[1].y > seen[0].y, "greatsword looks bigger: %s" % [seen])
	_a.loadout = sword
	var shield: Loadout = _duel.get("SHIELD") as Loadout
	for other: Loadout in [shield, load("res://fighter/loadouts/greatsword.tres") as Loadout]:
		_check(other.model != sword.model, "%s has its own model" % other.title)


## A weapon's own sound replaces the default, and on a guard it is the defender's that is heard.
func _test_weapon_sounds() -> void:
	var audio: Node = _duel.get_node("Audio")
	for loadout: Loadout in [_a.loadout, _duel.get("SHIELD") as Loadout]:
		for sound: String in loadout.sounds:
			_check(audio.has_node(sound), "%s is no sound" % sound)
	_duel.call("toggle_loadout", _b)
	var own: AudioStream = AudioStreamRandomizer.new()
	_b.loadout.sounds["Blocked"] = own
	_fresh()
	_guard(_b)
	_tick(0.3)
	_swing(_a)
	_duel.call("_resolve_hits")
	var player_node: AudioStreamPlayer = audio.get_node("Blocked_%d" % own.get_instance_id())
	_check(player_node.stream == own, "the shield's block is heard")
	_b.loadout.sounds.erase("Blocked")
	_b.loadout = _a.loadout
	_duel.call("restart")


func _test_no_dying() -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = "debug_immortal"
	press.pressed = true
	_duel.call("_unhandled_input", press)
	_fresh()
	_b.health = 1.0
	_swing(_a)
	_duel.call("_resolve_hits")
	_check(_b.health == 1.0 and _b.state != _b.dead, "nobody dies with no dying on")
	_duel.call("_unhandled_input", press)
	_check(not _a.immortal and not _b.immortal, "the key switches it off again")
	_check((_duel.call("apply_options", ["--nodie"]) as PackedStringArray).is_empty(), "--nodie")
	_check(_a.immortal and _b.immortal, "the start option switches it on")
	_duel.call("_unhandled_input", press)


## Heavy steps and leap landings raise dust; a heavy that does not step and a light do not.
func _test_dust() -> void:
	var dust: Dust = (_duel.get("_dust") as Dictionary)[_a]
	# Heavy, stepped, leap.
	var cases: Array[Array] = [
		[true, true, false], [true, false, false], [false, true, false], [false, false, true]
	]
	for case: Array in cases:
		_fresh()
		_a.press(&"heavy" if case[0] else &"light")
		_tick(STEP)
		_a.attack.stepped = case[1]
		_a.attack.leap = case[2]
		_a.attack.time = _a.attack.windup()
		dust.emitting = false
		_duel.call("_raise_dust", _a, STEP)
		var expected: bool = (case[0] and case[1]) or case[2]
		_check(dust.emitting == expected, "dust for heavy, stepped, leap %s" % [case])

	_fresh()
	_a.spend(_a.stamina)
	_a.change(_a.idle)
	dust.emitting = false
	_tick(STEP)
	var heard: Array[String] = []
	var record: Callable = func(sound: String) -> void: heard.append(sound)
	_duel.connect("sound_played", record)
	_duel.call("_raise_dust", _a, STEP)
	_duel.disconnect("sound_played", record)
	_check(dust.emitting, "dust as a fighter gives out")
	_check(heard == ["ExhaustedYours"], "and the drop says so: %s" % [heard])
	dust.emitting = false
	_tick(STEP)
	_duel.call("_raise_dust", _a, STEP)
	_check(not dust.emitting, "only once")
	# As the practice mode holds it.
	_a.exhaustion = _a.tuning.exhausted_time
	_tick(STEP)
	_duel.call("_raise_dust", _a, STEP)
	_check(not dust.emitting, "nor again when the time is held")

	var body: Node3D = _a.view.get("_body")
	var parts: Array[Node] = body.find_children("*", "MeshInstance3D")
	_check(not parts.is_empty(), "the fighter has a body to see")
	for part: MeshInstance3D in parts:
		var tinted: bool = part.material_override == _a.view.get("_material")
		_check(tinted, "%s takes the state colour" % part.name)
	_a.view.call("_pose", 1.0)
	var upright: float = body.scale.y
	_tick(0.5 / _a.tuning.exhausted_breath_rate)
	_a.view.call("_pose", 1.0)
	_check(body.scale.y < upright - _a.tuning.exhausted_breath * 0.5, "it heaves")

	_fresh()
	_b.spend(_b.stamina)
	_b.change(_b.idle)
	_swing(_a)
	_duel.call("_resolve_hits")
	var clash: Clash = _duel.get_node("Clash")
	var glow: StandardMaterial3D = clash.get("_glow")
	_check(clash.flatness == 1.0 and glow.no_depth_test, "a release opens a ring over the bodies")
	_check((_duel.get("_back") as Clash).emitting, "sparks off the back")
	_check((_duel.get("_dust") as Dictionary)[_b].emitting, "dust under the released")
	var skin: StandardMaterial3D = _b.view.get("_material")
	_b.view.call("_pose", STEP)
	_check(skin.emission_enabled, "the released flashes")
	_b.view.call("_pose", 1.0)
	_check(not skin.emission_enabled, "the flash passes")


func _test_parry_impact() -> void:
	var t: Tuning = _a.tuning
	var clash: Clash = _duel.get_node("Clash")
	_fresh()
	_a.press(&"light")
	_tick(STEP)
	_tick(_a.attack.windup() - STEP)
	_guard(_b)
	_tick(STEP * 2.0)
	_duel.call("_resolve_hits")
	_check(_b.riposte_left > 0.0, "the swing is parried")
	_check(_duel.get("hit_stop_left") == t.parry_hit_stop, "a parry has its own freeze")
	_check(_a.recoil.left(_a.clock) == t.parry_recoil, "the parried attacker is thrown off")
	_check(_b.recoil.left(_b.clock) == 0.0, "the one who parries stays steady")
	_check(clash.emitting, "a parry sparks")
	clash._process(STEP)
	var flash: MeshInstance3D = clash.get("_flash")
	_check(flash.visible, "a parry flashes")
	clash._process(t.flash_time)
	_check(not flash.visible, "the flash ends")


func _test_final_blow() -> void:
	var t: Tuning = _a.tuning
	(_duel.get("ai") as AiController).mode = AiController.Mode.IDLE
	_fresh()
	_b.health = 1.0
	_swing(_a)
	_duel.call("_resolve_hits")
	_check(_b.state == _b.dead, "the blow is the last")
	_check(_duel.get("hit_stop_left") == t.final_hit_stop, "the final blow freezes longest")
	var from: Vector3 = _b.position
	var held: float = _a.attack.time
	var speed: float = 0.0
	var smooth: bool = true
	while _duel.get("hit_stop_left") > STEP:
		_duel.call("_physics_process", STEP)
		smooth = smooth and _b.velocity.length() >= speed
		speed = _b.velocity.length()
	_check(smooth and speed > 0.0, "the loser gathers speed through the freeze")
	_check(_a.attack.time == held, "the winner holds still meanwhile")
	_frames(t.thrown_time)
	var thrown: Vector3 = _b.position - from
	_check(absf(thrown.length() - t.thrown_distance) < 0.2, "thrown %.2f m" % thrown.length())
	_check(thrown.dot(from - _a.position) > 0.0, "the loser flies away from the winner")
	_check(_b.dead.fallen() == 1.0 and _b.dead.height() < 0.01, "the loser lands")


func _test_riposte_cue() -> void:
	var hud: Node = _duel.get_node("Hud")
	var label: Label = hud.get("_riposte")
	_fresh()
	hud.call("refresh", _duel)
	_check(not label.visible, "no riposte cue without a parry")
	_a.riposte_left = _a.tuning.riposte_window
	hud.call("refresh", _duel)
	_a.view.call("_pose", STEP)
	_check(label.visible, "the screen says a riposte is ready")
	var blade: MeshInstance3D = _a.get_node("SwordPivot/Wrist/Blade")
	_check(blade.material_override == FighterView.RIPOSTE_GLOW, "the blade glows")
	_check(blade.scale.x > 1.0, "the blade is thicker")
	var bar: ProgressBar = hud.get("_riposte_bar")
	_a.riposte_left = _a.tuning.riposte_window / 2.0
	hud.call("refresh", _duel)
	_check(bar.visible and absf(bar.ratio - 0.5) < 0.05, "the bar shrinks with the window")
	_a.spend(_a.stamina)
	hud.call("refresh", _duel)
	_a.view.call("_pose", STEP)
	_check(not label.visible and not bar.visible, "exhaustion withdraws the riposte")
	_check(blade.material_override == null and blade.scale.x == 1.0, "the glow clears")


func _has_row(script: GDScript, property: Dictionary) -> bool:
	var panel: TuningPanel = TuningPanel.new()
	root.add_child(panel)
	panel.build([script.new()] as Array[Resource])
	var found: bool = panel.find_children("*", "Label", true, false).any(
		func(label: Label) -> bool: return label.text.get_slice(":", 0) == property.name
	)
	panel.free()
	return found


## One part of a vector slides on its own, both ways, and leaves the others.
func _test_vector_sliders() -> void:
	var scratch: Loadout = Loadout.new()
	var panel: TuningPanel = TuningPanel.new()
	root.add_child(panel)
	panel.build([scratch] as Array[Resource])
	var before: Vector3 = scratch.rest_offset
	for label: Label in panel.find_children("*", "Label", true, false):
		if label.text == "rest_offset:z":
			var head: Node = label.get_parent()
			(head.get_parent().get_child(head.get_index() + 1) as HSlider).value = -0.2
	var after: Vector3 = Vector3(before.x, before.y, -0.2)
	_check(scratch.rest_offset.is_equal_approx(after), "a vector part: %s" % scratch.rest_offset)
	panel.free()


## A loadout follows the base until it sets a value of its own, and again once set back.
func _test_loadout_base() -> void:
	var base: Loadout = Loadout.new()
	base.reach = 2.5
	var mine: Loadout = Loadout.new()
	mine.move_speed = 3.0
	var shared: LoadoutBase = LoadoutBase.new(base, [mine])
	_check(mine.reach == 2.5 and mine.move_speed == 3.0, "follows the base where unset")
	base.move_speed = 4.0
	shared.edited(base, "move_speed")
	base.reach = 2.7
	shared.edited(base, "reach")
	_check(mine.reach == 2.7 and mine.move_speed == 3.0, "only unset values follow a change")
	shared.strip()
	_check(mine.reach == Loadout.new().reach, "a followed value is not saved")
	shared.restore()
	_check(mine.reach == 2.7, "and comes back after")
	mine.move_speed = 4.0
	shared.edited(mine, "move_speed")
	_check(shared.follows(mine, "move_speed"), "set back to the base, it follows again")


func _test_loadout_list() -> void:
	var listed: Array = (_duel.get("LOADOUTS") as Dictionary).values()
	for file: String in DirAccess.get_files_at("res://fighter/loadouts"):
		if file.ends_with(".tres"):
			_check(load("res://fighter/loadouts/" + file) in listed, "%s cannot be picked" % file)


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
	var picker: ColorPickerButton = panel.find_children("*", "ColorPickerButton", true, false)[0]
	picker.color_changed.emit(Color.GREEN)
	_check(scratch.hit_color == Color.GREEN, "a colour picker changes its value")

	var sliders: Array[Node] = panel.find_children("*", "HSlider", true, false)
	var hidden: int = 0
	for slider: HSlider in sliders:
		if not (slider.get_parent() as Control).visible:
			hidden += 1
	_check(
		sliders.all(func(s: HSlider) -> bool: return not s.scrollable),
		"the wheel does not change a value"
	)
	_check(sliders.size() > 0 and hidden == sliders.size(), "every slider is in a closed category")

	_check(
		not panel.find_children("*", "Button", true, false).any(
			func(b: Button) -> bool: return b.text == "+ Resource"
		),
		"no empty engine category"
	)

	for script: GDScript in [Tuning as GDScript, Loadout as GDScript]:
		var texts: Dictionary[String, String] = TuningPanel.descriptions(script)
		for property: Dictionary in (script.new() as Resource).get_property_list():
			if not property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				continue
			# A new kind of value needs a row in the panel, or it cannot be tuned while playing.
			if not property.type in [TYPE_BOOL, TYPE_STRING, TYPE_OBJECT, TYPE_DICTIONARY]:
				_check(texts.has(property.name), "%s has no ## description" % property.name)
				_check(_has_row(script, property), "%s has no row in the panel" % property.name)

	_check(not panel.open("nothing"), "an unknown category is refused")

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
	var head: Node = section.get_child(0)
	var slider: HSlider = section.get_child(1)
	var reset: Button = head.get_child(1)
	var stored: float = scratch.camera_distance
	slider.value = 5.0
	_check(reset.visible, "a changed value is marked")
	reset.pressed.emit()
	_check(scratch.camera_distance == stored and not reset.visible, "reset brings the value back")
	(head.get_child(2) as SpinBox).value = 5.0
	_check(slider.value == 5.0 and scratch.camera_distance == 5.0, "a typed value applies")
	_check(status.text == "Unsaved changes", "a change is flagged: " + status.text)
	save.pressed.emit()
	_check(status.text.begins_with("Saved at "), "saving says so: " + status.text)
	_check(panel.changes(scratch).is_empty(), "nothing differs after a save")
	scratch.camera_height += 1.0
	var changed: PackedStringArray = panel.changes(scratch)
	_check(changed.size() == 1 and changed[0].contains("camera_height"), "a change: %s" % changed)
	scratch.camera_height -= 1.0
	var saved: Tuning = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	_check(saved != null and saved.camera_distance == 5.0, "the file holds the new value")
	_check(not reset.visible, "a saved value is no longer marked")
	panel.free()


func _test_short_windup_swoosh() -> void:
	var ai: AiController = _duel.get("ai")
	var sounds: Array[String] = []
	var record: Callable = func(sound: String) -> void: sounds.append(sound)
	_duel.connect("sound_played", record)
	ai.mode = AiController.Mode.IDLE
	var windup: float = _a.loadout.light_windup
	for length: float in [0.05, windup]:
		_a.loadout.light_windup = length
		_fresh()
		sounds.clear()
		_a.press(&"light")
		for i: int in roundi(1.0 / STEP):
			_duel.call("_physics_process", STEP)
		_check(sounds.count("Swing") == 1, "one swoosh with a %.2f s wind-up" % length)
	_a.loadout.light_windup = windup
	ai.mode = AiController.Mode.NORMAL
	_duel.disconnect("sound_played", record)


func _test_state_sounds() -> void:
	var heard: Array[String] = []
	var record: Callable = func(sound: String) -> void: heard.append(sound)
	_duel.connect("sound_played", record)
	for action: StringName in [&"dodge", &"jump"]:
		_fresh()
		heard.clear()
		_a.press(action)
		for i: int in 3:
			_tick(STEP)
			(_duel.get("audio") as DuelAudio).swoosh(_a, STEP)
		_check(heard == [String(action).capitalize()], "%s is heard once: %s" % [action, heard])

	_fresh()
	heard.clear()
	_a.press(&"heavy")
	_tick(STEP)
	_a.attack.time = _a.attack.windup()
	(_duel.get("audio") as DuelAudio).swoosh(_a, _a.attack.windup())
	_check(heard == ["HeavySwing"], "a heavy swing has its own swoosh: %s" % [heard])

	_fresh()
	_swing(_a)
	heard.clear()
	_duel.call("_resolve_hits")
	_check(heard.has("Stagger") and not heard.has("Release"), "a stagger: %s" % [heard])

	_fresh()
	_b.spend(_b.stamina)
	_b.change(_b.idle)
	_swing(_a)
	heard.clear()
	_duel.call("_resolve_hits")
	_check(heard.has("Release") and not heard.has("Stagger"), "a release: %s" % [heard])

	var hit: AudioStreamPlayer = _duel.get_node("Audio/Hit")
	var levels: Array[Vector2] = []
	for heavy: bool in [false, true, false]:
		_fresh()
		_swing(_a, heavy)
		_duel.call("_resolve_hits")
		levels.append(Vector2(hit.volume_db, hit.pitch_scale))
	_check(levels[1].x > levels[0].x and levels[1].y < levels[0].y, "a heavy is louder and deeper")
	_check(levels[2] == levels[0], "the weighing does not add up")
	var bus: int = AudioServer.get_bus_index(hit.bus)
	_check(bus > 0, "heard in the arena")

	var t: Tuning = _a.tuning
	var before: float = hit.volume_db
	t.volume_hit *= 0.5
	t.echo_amount *= 2.0
	_fresh()
	_swing(_a)
	_duel.call("_resolve_hits")
	_check(hit.volume_db < before - 5.0, "a level slider is heard at once")
	var echo: AudioEffectReverb = AudioServer.get_bus_effect(bus, 0)
	_check(is_equal_approx(echo.wet, t.echo_amount), "so is the echo")
	t.volume_hit *= 2.0
	t.echo_amount /= 2.0
	for sound: Node in _duel.get_node("Audio").get_children():
		var key: String = String(sound.name).trim_suffix("Yours").trim_suffix("Theirs")
		if not String(sound.name).contains("_"):
			_check(t.get("volume_" + key.to_snake_case()) != null, "%s has a slider" % sound.name)
	_duel.disconnect("sound_played", record)


## Degrees the blade moves over the `span` seconds that end at `time`.
func _test_weighted_pitch() -> void:
	var t: Tuning = _a.tuning
	var before: float = t.sound_weight_pitch
	t.sound_weight_pitch = 1.0
	(_duel.get("audio") as DuelAudio).play("Swing", _a.loadout, 1.0)
	var swing: AudioStreamPlayer = _duel.get_node("Audio/Swing")
	_check(swing.pitch_scale > 0.0, "the deepest sound still has a pitch")
	t.sound_weight_pitch = before


func _blade_travel(time: float, span: float) -> float:
	# The first cut goes right to left, towards smaller angles.
	return _blade_angle(time - span) - _blade_angle(time)


## Where the blade points: the hand's angle plus the wrist's whip.
func _blade_angle(time: float) -> float:
	_a.attack.time = time
	return (_a.view.swing_pose() as Vector2).x + (_a.view.whip() as float)


## What is drawn matches the rules: the blade reaches and a guard crosses the body.
func _test_debug_camera() -> void:
	_fresh()
	var looking: DebugCamera = _duel.get("_spectator")
	var body: Node3D = _a.get_node("Body")
	looking.next_view()
	_check(looking.flying(), "free flight takes the keys from the fighter")
	var park: InputEventKey = InputEventKey.new()
	park.physical_keycode = KEY_F
	park.pressed = true
	looking.call("_unhandled_input", park)
	_check(looking.active() and not looking.flying(), "a parked camera gives them back")
	looking.call("_unhandled_input", park)
	var note: MarkNote = _duel.get("_note")
	note.open("", "")
	var at: Vector3 = looking.position
	Input.action_press("move_forward")
	looking.call("_process", 0.1)
	_check(looking.position == at, "typing a note does not fly the camera")
	note.visible = false
	root.gui_release_focus()
	looking.call("_process", 0.1)
	_check(looking.position != at, "the keys fly it once the note is gone")
	Input.action_release("move_forward")

	var game: DuelCamera = _duel.get_node("Camera")
	_a.locked_on = false
	var yaw: float = game.yaw
	Input.action_press("look_left")
	game.follow(_a, _b, 0.1)
	_check(game.yaw == yaw, "the arrows leave the game camera alone behind a debug view")
	Input.action_release("look_left")
	_a.locked_on = true
	while looking.view != DebugCamera.View.YOUR_EYES:
		looking.next_view()
	_check(not body.visible, "your own eyes never see your body")
	looking.next_view()
	_check(not looking.active() and body.visible, "and the game view shows it again")


func _test_slanted_cut() -> void:
	_fresh()
	_a.press(&"light")
	_tick(STEP)
	var sword: Node3D = _a.get_node("SwordPivot")
	var w: Loadout = _a.loadout
	_a.attack.time = _a.attack.windup() - w.swing_time + 0.001
	_a.view._process(1.0)
	_check(sword.rotation_degrees.x > 0.0, "a slanted cut is drawn back raised")
	_a.attack.time = _a.attack.windup() + w.follow_time
	_a.view._process(1.0)
	_check(sword.rotation_degrees.x < 0.0, "and ends below the hit")
	var player: AnimationPlayer = _a.get_node("Body/Model/AnimationPlayer")
	_a.view.call("_animate")
	_check(player.assigned_animation.begins_with("mirror/"), "the first cut's body is mirrored")

	var level: Loadout = w.duplicate()
	level.cut_raise = 0.0
	level.cut_drop = 0.0
	level.rest_pitch = 0.0
	_a.loadout = level
	_a.attack.time = _a.attack.windup() - w.swing_time + 0.001
	_a.view._process(1.0)
	_check(absf(sword.rotation_degrees.x) < 0.5, "a level cut is not raised")
	_a.loadout = w


func _test_movement_clips() -> void:
	_fresh()
	var player: AnimationPlayer = _b.get_node("Body/Model/AnimationPlayer")
	var moves: Dictionary[Vector3, StringName] = {
		Vector3.FORWARD: &"walk/Running_A",
		Vector3.BACK: &"step/Walking_Backwards",
		Vector3.LEFT: &"step/Running_Strafe_Left",
		Vector3.RIGHT: &"step/Running_Strafe_Right",
		Vector3.ZERO: &"Idle_A",
	}
	for way: Vector3 in moves:
		_b.velocity = _b.global_basis * way * _b.loadout.move_speed
		_b.view.call("_animate")
		_check(player.assigned_animation == moves[way], "moving %s plays %s" % [way, moves[way]])


## A dodge clip that travels on its own would leave the weapons behind.
func _test_dodge_in_place() -> void:
	var skeleton: Skeleton3D = _a.get_node("Body/Model/Rig_Medium/Skeleton3D")
	var hips: int = skeleton.find_bone("hips")
	for way: Vector3 in [Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
		_fresh()
		_a.move_dir = way
		_a.press(&"dodge")
		_tick(_a.loadout.dodge_time * 0.8)
		_a.view.call("_animate")
		var at: Vector3 = skeleton.get_bone_global_pose(hips).origin
		_check(Vector2(at.x, at.z).length() < 0.1, "the body stays with a dodge %v: %v" % [way, at])
	_a.move_dir = Vector3.ZERO


func _test_flinch_clips() -> void:
	var player: AnimationPlayer = _a.view.get("_player")
	var t: Tuning = _a.tuning
	for case: Array in [[t.hit_stagger, "Hit_A"], [t.guard_break_stagger, "Hit_B"]]:
		_fresh()
		_a.stun(case[0])
		_tick(case[0] / 2.0)
		_a.view.call("_animate")
		var halfway: float = player.current_animation_position / player.current_animation_length
		_check(player.assigned_animation == case[1], "a stagger plays %s" % case[1])
		_check(absf(halfway - 0.5) < 0.1, "%s lasts as long as the stagger" % case[1])


## The hand goes up with the blade and is back by the blow, and the head stays straight.
func _test_leap_pose() -> void:
	_fresh()
	_a.press(&"jump")
	_tick(STEP)
	_a.press(&"light")
	_tick(STEP)
	_tick(_a.attack.swing_start() - _a.attack.time - STEP)
	for i: int in 30:
		_a.view.call("_process", STEP)
	var raised: Vector3 = _a.view.get("_leap_grip")
	_check(raised.distance_to(_a.loadout.leap_grip) < 0.05, "a leap raises the hand: %s" % raised)
	var head: LevelHead = _a.view.get("_level_head")
	head.call("_process_modification_with_delta", STEP)
	var skeleton: Skeleton3D = head.get_skeleton()
	var pose: Basis = skeleton.get_bone_global_pose(skeleton.find_bone("head")).basis
	var up: Vector3 = (skeleton.global_basis.orthonormalized() * pose).y.normalized()
	_check(up.dot(Vector3.UP) > 0.99, "the head stays level in a leap: %s" % up)
	_tick(_a.attack.windup() - _a.attack.time)
	for i: int in 30:
		_a.view.call("_process", STEP)
	var at_hit: Vector3 = _a.view.get("_leap_grip")
	_check(at_hit.length() < 0.05, "the hand is back by the blow: %s" % at_hit)


func _test_creeping_charge() -> void:
	_fresh()
	_a.heavy_held = true
	_a.press(&"heavy")
	_tick(_a.loadout.heavy_windup)
	_a.velocity = -_a.global_basis.z * _a.loadout.move_speed * _a.loadout.charge_move_scale
	_a.view.call("_animate")
	var player: AnimationPlayer = _a.view.get("_player")
	_check(_a.attack.charging, "the heavy is charging")
	_check(player.assigned_animation == &"walk/Walking_A", "a creeping charge walks")


## The edge is the blade's -X: down at rest, and first into each sideways cut.
func _test_edge_leads() -> void:
	_fresh()
	var blade: Node3D = _a.get_node("SwordPivot/Wrist/Blade")
	for i: int in 30:
		_a.view.call("_process", STEP)
	_check(absf(blade.rotation_degrees.z - 90.0) < 1.0, "the edge is down at rest")
	for chained: int in 2:
		_fresh()
		_a.press(&"light")
		_tick(STEP)
		_a.attack.chained = chained
		_tick(_a.attack.windup() - _a.attack.time - STEP)
		for i: int in 30:
			_a.view.call("_process", STEP)
		var edge: Vector3 = _a.global_basis.inverse() * -blade.global_basis.x.normalized()
		var way: float = -1.0 if chained == 0 else 1.0
		_check(edge.x * way > 0.8, "the edge leads cut %d: %s" % [chained, edge])


func _test_poses() -> void:
	_fresh()
	_b.view.call("_pose", 1.0)
	var blade: MeshInstance3D = _b.get_node("SwordPivot/Wrist/Blade")
	var tip: float = (
		_b.get_node("SwordPivot/Wrist").position.z
		+ blade.position.z
		- blade.mesh.get_aabb().size.z * blade.scale.z / 2.0
	)
	_check(is_equal_approx(-tip, _b.loadout.reach), "the tip ends at the reach: %f" % -tip)
	var left: Marker3D = _b.view.get("_left_grip")
	var hilt: Node3D = _b.get_node("SwordPivot/Wrist")
	var shield: Node3D = _b.get_node("Shield")
	var held: Node3D = shield if _b.loadout.has_shield else hilt
	_check(left.global_position.distance_to(held.global_position) < 0.2, "the left hand holds")
	_b.block_held = true
	_tick(STEP)
	_b.view.call("_pose", 1.0)
	var sword: Node3D = _b.get_node("SwordPivot")
	_check(sword.position.x > 0.5 and sword.rotation_degrees.y > 80.0, "the guard lies across")
