extends SceneTree
## Compiles every script in one Godot run. Errors are printed and fail tools/check.sh.


func _initialize() -> void:
	_check.call_deferred("res://")


func _check(dir: String) -> void:
	_walk(dir)
	quit()


func _walk(dir: String) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			_walk(dir.path_join(sub))
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == "gd":
			var script: GDScript = load(dir.path_join(file)) as GDScript
			if script == null or not script.can_instantiate():
				push_error("Script does not compile: " + dir.path_join(file))
