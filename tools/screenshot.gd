extends SceneTree
## Runs the duel briefly with debug views on and saves a picture.
## godot --path . --script res://tools/screenshot.gd -- <file.png> [frames] [panel] [presses]
##     [start options]
## A press is press:<input action or key name>, done in order before the picture is taken:
## press:debug_camera press:H


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The duel reads the "--" start options itself.
	var args: Array = Array(OS.get_cmdline_user_args()).filter(
		func(arg: String) -> bool: return not arg.begins_with("--")
	)
	var presses: Array = args.filter(func(arg: String) -> bool: return arg.begins_with("press:"))
	args = args.filter(func(arg: String) -> bool: return not arg.begins_with("press:"))
	var duel: Node = (load("res://duel/duel.tscn") as PackedScene).instantiate()
	root.add_child(duel)
	(duel.get_node("Hud") as Hud).show_debug = true
	(duel.get_node("Player") as Fighter).show_hitbox = true
	(duel.get_node("Enemy") as Fighter).show_hitbox = true
	(duel.get_node("TuningPanel") as TuningPanel).visible = args.size() > 2
	for press: String in presses:
		if not await _press(press.trim_prefix("press:")):
			quit(1)
			return
	for i: int in int(args[1]) if args.size() > 1 else 120:
		await physics_frame
	await RenderingServer.frame_post_draw
	quit(root.get_texture().get_image().save_png(args[0]))


## Down and up again, with time in between for the duel to see it.
func _press(what: String) -> bool:
	var event: InputEvent
	if InputMap.has_action(what):
		event = InputEventAction.new()
		event.action = what
	else:
		event = InputEventKey.new()
		event.physical_keycode = OS.find_keycode_from_string(what)
		if event.physical_keycode == KEY_NONE:
			push_error("not an input action or a key: %s" % what)
			return false
	for down: bool in [true, false]:
		event = event.duplicate()
		event.set("pressed", down)
		Input.parse_input_event(event)
		for i: int in 10:
			await physics_frame
	return true
