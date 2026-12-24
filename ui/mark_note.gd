class_name MarkNote
extends CanvasLayer
## A line to say what felt wrong at a mark. Each mark is added to a file, to be read after playing.

signal closed

## Inside the project and ignored by git. The run logs are not kept for long; this file is.
var path: String = "res://build/marks.txt"

var _context: String = ""
var _edit: LineEdit = LineEdit.new()


func _init() -> void:
	visible = false
	_edit.placeholder_text = "What felt wrong? Enter saves, Escape saves without a note."
	_edit.position = Vector2(256.0, 500.0)
	_edit.size.x = 640.0
	_edit.text_submitted.connect(_close)
	_edit.gui_input.connect(
		func(event: InputEvent) -> void:
			if event.is_action_pressed("ui_cancel"):
				_edit.accept_event()
				_close("")
	)
	add_child(_edit)


func open(context: String) -> void:
	_context = context
	_edit.clear()
	visible = true
	_edit.grab_focus()
	_edit.edit()


func _close(note: String) -> void:
	visible = false
	_edit.release_focus()
	var line: String = "%s | %s | %s" % [Time.get_datetime_string_from_system(), _context, note]
	print(line)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var exists: bool = FileAccess.file_exists(path)
	var file: FileAccess = FileAccess.open(
		path, FileAccess.READ_WRITE if exists else FileAccess.WRITE
	)
	if file == null:
		push_error("Could not save the mark to %s: %s" % [path, FileAccess.get_open_error()])
	else:
		file.seek_end()
		file.store_line(line)
	closed.emit()
