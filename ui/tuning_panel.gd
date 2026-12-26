class_name TuningPanel
extends CanvasLayer
## A slider per number and a picker per colour in the given resources. Changes apply at once.
## A row that differs from its file is highlighted and can be reset.
## The (?) on a row shows the comment above the value in its script.

signal saved
## A value changed by hand may have changed others that follow it.
signal followed

const CHANGED: Color = Color(1.0, 0.8, 0.2)

var _status: Label
var _scroll: ScrollContainer
var _toggles: Array[Button] = []
var _shared: LoadoutBase
## True while rows are moved to show what they follow.
var _showing: bool = false


func build(resources: Array[Resource], shared: LoadoutBase = null) -> void:
	_shared = shared
	var frame: PanelContainer = PanelContainer.new()
	frame.position = Vector2(780.0, 70.0)
	frame.size = Vector2(360.0, 515.0)
	add_child(frame)
	var column: VBoxContainer = VBoxContainer.new()
	frame.add_child(column)
	# Save and its message stay above the list, so they are always in view.
	var save: Button = Button.new()
	save.text = "Save to files"
	save.focus_mode = Control.FOCUS_NONE
	save.pressed.connect(_save.bind(resources))
	column.add_child(save)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(rows)
	for resource: Resource in resources:
		var header: Label = Label.new()
		header.text = "--- %s ---" % resource.resource_path.get_file().get_basename()
		rows.add_child(header)
		var defaults: Resource = (resource.get_script() as GDScript).new()
		var texts: Dictionary[String, String] = descriptions(resource.get_script())
		var title: String = ""
		var section: VBoxContainer = rows
		for property: Dictionary in resource.get_property_list():
			if property.usage & PROPERTY_USAGE_GROUP:
				title = property.name
			elif (
				property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE
				and property.type in [TYPE_FLOAT, TYPE_COLOR, TYPE_VECTOR2, TYPE_VECTOR3]
			):
				# Made on the first row, so the engine's own empty groups get no category.
				if title != "":
					section = _add_section(rows, title)
					title = ""
				var help: String = texts.get(property.name, "")
				if property.type == TYPE_COLOR:
					_add_color_row(section, resource, property.name)
					_add_help(section, help)
					continue
				var parts: Array[String] = [""]
				if property.type == TYPE_VECTOR2:
					parts = [":x", ":y"]
				elif property.type == TYPE_VECTOR3:
					parts = [":x", ":y", ":z"]
				for part: String in parts:
					var key: String = property.name + part
					var default: float = defaults.get_indexed(key)
					_add_row(section, resource, key, default, part != "")
					_add_help(section, help)


## The `##` comment above each exported value, by name. Empty in a build without sources.
static func descriptions(script: GDScript) -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	var comment: PackedStringArray = []
	for line: String in script.source_code.split("\n"):
		if line.begins_with("## "):
			comment.append(line.substr(3))
			continue
		if line.begins_with("@export var ") and not comment.is_empty():
			found[line.get_slice(" ", 2).trim_suffix(":")] = "\n".join(comment)
		comment.clear()
	return found


## Shows the panel with every category whose title starts with `prefix` open.
## False if there is none.
func open(prefix: String) -> bool:
	var found: Array[Button] = _toggles.filter(
		func(toggle: Button) -> bool:
			return (toggle.get_meta("title") as String).to_lower().begins_with(prefix.to_lower())
	)
	if prefix.is_empty() or found.is_empty():
		return false
	for toggle: Button in found:
		toggle.button_pressed = true
	visible = true
	_scroll_to(found[0])
	return true


func _scroll_to(toggle: Button) -> void:
	# The list has no positions until it has been laid out.
	for i: int in 2:
		await get_tree().process_frame
	_scroll.scroll_vertical = int(toggle.position.y)


func _save(resources: Array[Resource]) -> void:
	if _shared != null:
		_shared.strip()
	_status.text = "Saved at %s" % Time.get_time_string_from_system()
	var failed: bool = false
	for resource: Resource in resources:
		# So a playtest log shows what was tuned, and what was changed by accident.
		# Read before saving, printed only if the file was really written.
		var altered: PackedStringArray = changes(resource)
		var error: Error = ResourceSaver.save(resource)
		if error != OK:
			failed = true
			_status.text = "Save failed, see the log"
			push_error("Could not save %s: %s" % [resource.resource_path, error_string(error)])
			continue
		for change: String in altered:
			print("Saved ", change)
	if _shared != null:
		_shared.restore()
	if not failed:
		saved.emit()


## What saving would alter in the file, as "file name: old -> new".
func changes(resource: Resource) -> PackedStringArray:
	var found: PackedStringArray = []
	var path: String = resource.resource_path
	if not FileAccess.file_exists(path):
		return found
	var file: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	for property: Dictionary in resource.get_property_list():
		if not property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var before: Variant = file.get(property.name)
		var now: Variant = resource.get(property.name)
		if before != now:
			found.append("%s %s: %s -> %s" % [path.get_file(), property.name, before, now])
	return found


## A category that starts closed; click its title to open it.
func _add_section(rows: VBoxContainer, title: String) -> VBoxContainer:
	var toggle: Button = Button.new()
	toggle.text = "+ " + title
	toggle.toggle_mode = true
	toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	toggle.focus_mode = Control.FOCUS_NONE
	rows.add_child(toggle)
	toggle.set_meta("title", title)
	_toggles.append(toggle)
	var section: VBoxContainer = VBoxContainer.new()
	section.visible = false
	rows.add_child(section)
	toggle.toggled.connect(
		func(open: bool) -> void:
			section.visible = open
			toggle.text = ("- " if open else "+ ") + title
	)
	return section


## `key` is a property, or one part of a vector such as "rest_offset:x". A part of a vector is a
## position, so it always slides both ways.
func _add_row(
	rows: VBoxContainer, resource: Resource, key: String, default: float, both_ways: bool
) -> void:
	var value: float = resource.get_indexed(key)
	var head: HBoxContainer = _add_head(rows, key)
	var slider: HSlider = HSlider.new()
	# From the built-in default too, so saving a low value does not shrink the range.
	slider.max_value = maxf(1.0, maxf(default, value) * 3.0)
	# Some curves are negative.
	slider.min_value = minf(0.01, minf(default, value) * 3.0)
	if both_ways:
		slider.min_value = -slider.max_value
		slider.min_value = minf(slider.min_value, minf(default, value) * 3.0)
	slider.step = 0.01
	slider.value = value
	slider.focus_mode = Control.FOCUS_NONE
	# The wheel scrolls the list; over a slider it must not change the value on the way.
	slider.scrollable = false
	rows.add_child(slider)
	# For typing an exact value. Shares the slider's range and value.
	var box: SpinBox = SpinBox.new()
	head.add_child(box)
	slider.share(box)
	var typed: LineEdit = box.get_line_edit()
	# Gives the keys back to the fight.
	typed.text_submitted.connect(func(_text: String) -> void: typed.release_focus.call_deferred())
	# The value in the file: as stored, and as the slider shows it.
	var file: Array[float] = [value, slider.value]
	var mark: Callable = func() -> void: _mark(head, not is_equal_approx(slider.value, file[1]))
	var name: String = key.get_slice(":", 0)
	# Whether the file leaves this value to the base.
	var left: Array[bool] = [_shared != null and _shared.follows(resource, name)]
	slider.value_changed.connect(
		func(v: float) -> void:
			if _showing:
				return
			resource.set_indexed(key, v)
			if _shared != null:
				_shared.edited(resource, name)
				followed.emit()
			mark.call()
			_status.text = "Unsaved changes"
	)
	(head.get_child(1) as Button).pressed.connect(
		func() -> void:
			var back: float = file[0]
			if left[0]:
				back = _shared.base.get_indexed(key)
			slider.value = back
			resource.set_indexed(key, back)
			if _shared != null:
				_shared.edited(resource, name)
			mark.call()
	)
	followed.connect(
		func() -> void:
			if _shared.follows(resource, name):
				_showing = true
				slider.value = resource.get_indexed(key)
				_showing = false
				file[0] = resource.get_indexed(key)
				file[1] = slider.value
				mark.call()
	)
	saved.connect(
		func() -> void:
			file[0] = resource.get_indexed(key)
			file[1] = slider.value
			left[0] = _shared != null and _shared.follows(resource, name)
			mark.call()
	)


func _add_color_row(rows: VBoxContainer, resource: Resource, key: String) -> void:
	var head: HBoxContainer = _add_head(rows, key)
	var picker: ColorPickerButton = ColorPickerButton.new()
	picker.color = resource.get(key)
	picker.edit_alpha = false
	picker.custom_minimum_size.y = 24.0
	picker.focus_mode = Control.FOCUS_NONE
	rows.add_child(picker)
	var file: Array[Color] = [picker.color]
	picker.color_changed.connect(
		func(color: Color) -> void:
			resource.set(key, color)
			if _shared != null:
				_shared.edited(resource, key)
			_mark(head, color != file[0])
			_status.text = "Unsaved changes"
	)
	(head.get_child(1) as Button).pressed.connect(
		func() -> void:
			picker.color = file[0]
			picker.color_changed.emit(file[0])
	)
	saved.connect(
		func() -> void:
			file[0] = picker.color
			_mark(head, false)
	)


## Puts the icon at the end of the row added last: its name line is the last box in `rows`.
func _add_help(rows: VBoxContainer, text: String) -> void:
	var heads: Array[Node] = rows.get_children().filter(
		func(node: Node) -> bool: return node is HBoxContainer
	)
	var icon: Label = Label.new()
	icon.text = "(?)"
	icon.tooltip_text = text
	# Labels ignore the mouse by default, and then show no tooltip.
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	heads.back().add_child(icon)


## The name of a value, and its reset button.
func _add_head(rows: VBoxContainer, key: String) -> HBoxContainer:
	var head: HBoxContainer = HBoxContainer.new()
	rows.add_child(head)
	var label: Label = Label.new()
	label.text = key
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	var reset: Button = Button.new()
	reset.text = "Reset"
	reset.focus_mode = Control.FOCUS_NONE
	reset.visible = false
	head.add_child(reset)
	return head


func _mark(head: HBoxContainer, changed: bool) -> void:
	(head.get_child(0) as Label).modulate = CHANGED if changed else Color.WHITE
	(head.get_child(1) as Button).visible = changed
