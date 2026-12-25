extends SceneTree
## Saves one picture of resting stances: a row each, seen three-quarter, from the side and behind.
## godot --path . --script res://tools/stances.gd -- <file.png> [stance...]
## A stance is a loadout file's name (katana), or that with other values to compare, as
## katana:angle,pitch,right,up,back (katana:0,25,0,-0.42,-0.08). Without any: every loadout.

## Degrees the camera goes round the fighter, one for each column.
const TURNS: Array[float] = [45.0, 90.0, 180.0]
const TILE: int = 400
## Ticks for the pose to settle.
const SETTLE: int = 40


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("give the file to save to")
		quit(1)
		return
	var stances: Array = Array(args.slice(1)) if args.size() > 1 else _every_loadout()
	var sheet: Image = Image.create(
		TILE * TURNS.size(), TILE * stances.size(), false, Image.FORMAT_RGBA8
	)
	for row: int in stances.size():
		var duel: Node = (load("res://duel/duel.tscn") as PackedScene).instantiate()
		root.add_child(duel)
		(duel.get_node("Hud") as CanvasLayer).visible = false
		(duel.get_node("Enemy") as Node3D).position = Vector3(0, 0, -30)
		var fighter: Fighter = duel.get_node("Player")
		var loadout: Loadout = _loadout(stances[row])
		if loadout == null:
			quit(1)
			return
		fighter.loadout = loadout
		var camera: Camera3D = Camera3D.new()
		camera.fov = 35.0
		duel.add_child(camera)
		for column: int in TURNS.size():
			for i: int in SETTLE:
				await physics_frame
			var back: Vector3 = Vector3(0, 0, -3.6).rotated(Vector3.UP, deg_to_rad(-TURNS[column]))
			var at: Vector3 = fighter.global_position
			camera.global_position = at + fighter.global_basis * (back + Vector3(0, 1.4, 0))
			camera.look_at(at + Vector3(0, 0.75, 0))
			camera.make_current()
			await process_frame
			await RenderingServer.frame_post_draw
			sheet.blit_rect(_tile(), Rect2i(0, 0, TILE, TILE), Vector2i(column, row) * TILE)
		duel.free()
	quit(sheet.save_png(args[0]))


func _every_loadout() -> Array:
	var files: Array = Array(DirAccess.get_files_at("res://fighter/loadouts"))
	return (
		files
		. filter(func(f: String) -> bool: return f.ends_with(".tres"))
		. map(func(f: String) -> String: return f.get_basename())
	)


func _loadout(stance: String) -> Loadout:
	var parts: PackedStringArray = stance.split(":")
	var path: String = "res://fighter/loadouts/%s.tres" % parts[0]
	var values: PackedStringArray = parts[1].split(",") if parts.size() > 1 else PackedStringArray()
	if not ResourceLoader.exists(path) or not values.size() in [0, 5]:
		push_error("not a stance: %s" % stance)
		return null
	var loadout: Loadout = (load(path) as Loadout).duplicate()
	if values.size() == 5:
		loadout.rest_angle = values[0].to_float()
		loadout.rest_pitch = values[1].to_float()
		loadout.rest_offset = Vector3(
			values[2].to_float(), values[3].to_float(), values[4].to_float()
		)
	return loadout


## The middle square of the screen.
func _tile() -> Image:
	var shot: Image = root.get_texture().get_image()
	shot.convert(Image.FORMAT_RGBA8)
	var side: int = shot.get_height()
	shot = shot.get_region(Rect2i((shot.get_width() - side) / 2, 0, side, side))
	shot.resize(TILE, TILE)
	return shot
