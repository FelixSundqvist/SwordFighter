extends SceneTree
## Runs the duel briefly with debug views on and saves a picture.
## godot --path . --script res://tools/screenshot.gd -- <file.png> [frames] [panel] [start options]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The duel reads the "--" start options itself.
	var args: Array = Array(OS.get_cmdline_user_args()).filter(
		func(arg: String) -> bool: return not arg.begins_with("--")
	)
	var duel: Node = (load("res://duel/duel.tscn") as PackedScene).instantiate()
	root.add_child(duel)
	(duel.get_node("Hud") as Hud).show_debug = true
	(duel.get_node("Player") as Fighter).show_hitbox = true
	(duel.get_node("Enemy") as Fighter).show_hitbox = true
	(duel.get_node("TuningPanel") as TuningPanel).visible = args.size() > 2
	for i: int in int(args[1]) if args.size() > 1 else 120:
		await physics_frame
	await RenderingServer.frame_post_draw
	quit(root.get_texture().get_image().save_png(args[0]))
