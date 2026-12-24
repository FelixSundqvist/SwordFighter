extends SceneTree
## Saves one picture of a swing: frames around the moment it lands, is blocked or is parried.
## godot --path . --fixed-fps 120 --script res://tools/capture_swing.gd --
##     <file.png> [light|heavy|leap] [game] [start options]
## "game" shows what the player sees, with what their own body hides; else high and to the side.
## Without options the opponent stands idle and in reach.

## Physics ticks from contact, denser where the blade is fastest.
# shortcut: fixed ticks fit the default swing and follow times; derive them if those change a lot.
const OFFSETS: Array[int] = [-36, -24, -12, -6, -3, -2, -1, 0, 3, 8, 16, 30]
const COLUMNS: int = 4
const TILE: Vector2i = Vector2i(480, 400)
const GAME_TILE: Vector2i = Vector2i(640, 360)
## Ticks before the press, so a blocking opponent has its guard up.
const SETTLE: int = 30
const TIMEOUT: int = 600
## Ticks between the jump and the attack that makes it a leap.
const LEAP_PRESS: int = 12

var _tile: Vector2i = TILE


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The duel reads the "--" start options itself.
	var args: Array = Array(OS.get_cmdline_user_args()).filter(
		func(arg: String) -> bool: return not arg.begins_with("--")
	)
	var from_game: bool = args.has("game")
	args.erase("game")
	if from_game:
		_tile = GAME_TILE
	var kind: String = args[1] if args.size() > 1 else "light"
	if args.is_empty() or kind not in ["light", "heavy", "leap"]:
		_fail("usage: capture_swing.gd -- <file.png> [light|heavy|leap] [game] [start options]")
		return
	var duel: Node = (load("res://duel/duel.tscn") as PackedScene).instantiate()
	# Defaults, set before the duel reads the start options so that those win.
	(duel.get("ai") as AiController).mode = AiController.Mode.IDLE
	duel.set("spawn", Vector3(0.0, 0.0, 0.9))
	root.add_child(duel)
	(duel.get_node("Hud") as Hud).visible = false
	var player: Fighter = duel.get_node("Player") as Fighter
	var enemy: Fighter = duel.get_node("Enemy") as Fighter
	# High and to the side: the swing is flat, so it reads best from above.
	var camera: Camera3D = Camera3D.new()
	camera.fov = 46.0
	# Its own viewport: the window's size and whether it is covered do not change the picture.
	var view: SubViewport = _viewport(_tile)
	view.add_child(camera)
	var middle: Vector3 = (player.position + enemy.position) / 2.0 + Vector3.UP * 0.8
	camera.look_at_from_position(middle + Vector3(2.6, 4.2, 1.4), middle)

	var frames: Array[Image] = []
	var contact: int = -1
	var clock: float = -1.0
	var process: int = 0
	for tick: int in TIMEOUT:
		if tick == SETTLE:
			player.press(&"jump" if kind == "leap" else StringName(kind))
		if kind == "leap" and tick == SETTLE + LEAP_PRESS:
			player.press(&"light")
		# The next tick has not run yet, so this shows the last one, posed by its frame.
		await physics_frame
		if tick > SETTLE and Engine.get_process_frames() != process + 1:
			_fail("a frame is not one physics tick: run with --fixed-fps 120")
			return
		process = Engine.get_process_frames()
		# Hit-stop freezes the fighters; those frames would all look the same.
		if tick < SETTLE or player.clock == clock:
			continue
		clock = player.clock
		if from_game:
			var seen: Camera3D = duel.get_node("Camera") as Camera3D
			camera.global_transform = seen.global_transform
			camera.fov = seen.fov
		frames.append(_draw(view))
		if contact < 0:
			if player.attack.has_hit:
				contact = frames.size() - 1
			elif frames.size() > -OFFSETS[0]:
				frames.pop_front()
		elif frames.size() > contact + OFFSETS[-1]:
			break
	if contact < 0 or frames.size() <= contact + OFFSETS[-1]:
		_fail("the swing never made contact")
		return
	var sheet: Image = await _sheet(frames, contact)
	# Stops the fight sounds, or Godot reports them as leaked at exit.
	duel.free()
	OS.delay_msec(100)
	await process_frame
	var error: Error = sheet.save_png(args[0])
	if error != OK:
		_fail("could not save %s: %s" % [args[0], error_string(error)])
		return
	quit()


func _fail(problem: String) -> void:
	push_error(problem)
	quit(1)


func _viewport(size: Vector2i) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	return view


func _draw(view: SubViewport) -> Image:
	RenderingServer.force_draw(false)
	return view.get_texture().get_image()


## Lays the chosen frames out left to right, top to bottom, each marked with its time.
func _sheet(frames: Array[Image], contact: int) -> Image:
	var rows: int = ceili(OFFSETS.size() / float(COLUMNS))
	var sheet: SubViewport = _viewport(_tile * Vector2i(COLUMNS, rows))
	for i: int in OFFSETS.size():
		var offset: int = OFFSETS[i]
		var tile: TextureRect = TextureRect.new()
		# A swing that lands very early has no frame that far back.
		tile.texture = ImageTexture.create_from_image(frames[maxi(0, contact + offset)])
		tile.position = Vector2(_tile * Vector2i(i % COLUMNS, i / COLUMNS))
		sheet.add_child(tile)
		var edge: ReferenceRect = ReferenceRect.new()
		edge.editor_only = false
		edge.size = Vector2(_tile)
		edge.border_color = Color.YELLOW if offset == 0 else Color.BLACK
		edge.border_width = 10.0 if offset == 0 else 2.0
		tile.add_child(edge)
		var label: Label = Label.new()
		var ms: int = roundi(offset * 1000.0 / Engine.physics_ticks_per_second)
		label.text = "CONTACT" if offset == 0 else "%+d ms  (%+d ticks)" % [ms, offset]
		label.position = Vector2(14.0, 10.0)
		label.add_theme_font_size_override("font_size", 28)
		label.add_theme_constant_override("outline_size", 8)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_color_override("font_color", Color.YELLOW if offset == 0 else Color.WHITE)
		tile.add_child(label)
	# A frame for the labels to lay out.
	await process_frame
	await physics_frame
	return _draw(sheet)
