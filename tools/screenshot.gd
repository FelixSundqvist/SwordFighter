extends "res://addons/workbench/capture/capture.gd"
## Runs the duel briefly with debug views on and saves a picture.
## godot --path . --script res://tools/screenshot.gd -- <file.png> [frames] [panel] [presses]
##     [start options]
## A press is press:<input action or key name>, done in order before the picture is taken:
## press:debug_camera press:H


func _run() -> void:
	var args: Array = _args()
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
	await _wait(int(args[1]) if args.size() > 1 else 120)
	quit((await _shot()).save_png(args[0]))
