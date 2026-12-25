extends SceneTree
## Saves a looping GIF of resting stance and two light cuts, variants side by side, as the player
## sees them. Needs ffmpeg.
## godot --path . --fixed-fps 120 --script res://tools/compare.gd -- <file.gif> <variant>...
##     --opponent=idle --you=katana --distance=2 --nodie
## A variant is a label, then loadout values to change: "low:rest_angle=30;cut_raise=20".

const TILE: Vector2i = Vector2i(440, 400)
## Physics ticks between pictures: 20 a second.
const EVERY: int = 6
## Share of the screen's height shown, and how far down that window starts.
const WINDOW: float = 0.62
const WINDOW_TOP: float = 0.22
## Pictures in the loop.
const LENGTH: int = 56
## Pictures at which the light button is pressed: a cut, and the one chained from it.
const PRESSES: Array[int] = [12, 22]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: Array = Array(OS.get_cmdline_user_args()).filter(
		func(arg: String) -> bool: return not arg.begins_with("--")
	)
	if args.size() < 2:
		push_error("give the file to save to, then at least one variant")
		quit(1)
		return
	var frames: String = "user://compare"
	DirAccess.make_dir_recursive_absolute(frames)
	var sheets: Array[Image] = []
	for i: int in LENGTH:
		sheets.append(Image.create(TILE.x * (args.size() - 1), TILE.y, false, Image.FORMAT_RGBA8))
	for column: int in args.size() - 1:
		if not await _record(args[column + 1], column, sheets):
			quit(1)
			return
	for i: int in LENGTH:
		sheets[i].save_png("%s/%03d.png" % [frames, i])
	var filter: String = "split[a][b];[a]palettegen[p];[b][p]paletteuse"
	var made: int = OS.execute(
		"ffmpeg",
		[
			"-y",
			"-framerate",
			str(Engine.physics_ticks_per_second / EVERY),
			"-i",
			ProjectSettings.globalize_path(frames) + "/%03d.png",
			"-vf",
			filter,
			args[0]
		]
	)
	quit(0 if made == 0 else 1)


func _record(variant: String, column: int, sheets: Array[Image]) -> bool:
	var duel: Node = (load("res://duel/duel.tscn") as PackedScene).instantiate()
	root.add_child(duel)
	(duel.get_node("Hud") as CanvasLayer).visible = false
	var fighter: Fighter = duel.get_node("Player")
	var loadout: Loadout = fighter.loadout.duplicate()
	var parts: PackedStringArray = variant.split(":", true, 1)
	for change: String in parts[1].split(";", false) if parts.size() > 1 else PackedStringArray():
		var pair: PackedStringArray = change.split("=")
		if pair.size() != 2 or not pair[0] in loadout:
			push_error("not a loadout value: %s" % change)
			return false
		loadout.set(pair[0], str_to_var(pair[1]))
	fighter.loadout = loadout
	var label: Label = Label.new()
	label.text = parts[0]
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_constant_override("outline_size", 12)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.add_child(label)
	duel.add_child(layer)
	# Time for the camera and pose to settle.
	for i: int in 90:
		await physics_frame
	for picture: int in LENGTH:
		if picture in PRESSES:
			fighter.press(&"light")
		for i: int in EVERY:
			await physics_frame
		for other: Fighter in [fighter, duel.get_node("Enemy")]:
			for words: Node in other.view.find_children("*", "Label3D", false, false):
				(words as Label3D).visible = false
		await process_frame
		await RenderingServer.frame_post_draw
		# The label sits in the screen's corner, so it is taken on its own.
		var shot: Image = root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		var height: int = roundi(shot.get_height() * WINDOW)
		var side: Vector2i = Vector2i(height * TILE.x / TILE.y, height)
		var from: Vector2i = Vector2i(
			(shot.get_width() - side.x) / 2, roundi(shot.get_height() * WINDOW_TOP)
		)
		var scene: Image = shot.get_region(Rect2i(from, side))
		scene.resize(TILE.x, TILE.y)
		var name_tag: Image = shot.get_region(Rect2i(0, 0, 420, 70))
		name_tag.resize(210, 35)
		var at: Vector2i = Vector2i(column * TILE.x, 0)
		sheets[picture].blit_rect(scene, Rect2i(Vector2i.ZERO, TILE), at)
		sheets[picture].blit_rect(name_tag, Rect2i(0, 0, 210, 35), at)
	duel.free()
	return true
