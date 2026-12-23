class_name TuningPanel
extends CanvasLayer
## A slider for every number in the given resources. Changes apply at once.

var _status: Label


func build(resources: Array[Resource]) -> void:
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
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for resource: Resource in resources:
		var header: Label = Label.new()
		header.text = "--- %s ---" % resource.resource_path.get_file().get_basename()
		rows.add_child(header)
		var defaults: Resource = (resource.get_script() as GDScript).new()
		var title: String = ""
		var section: VBoxContainer = rows
		for property: Dictionary in resource.get_property_list():
			if property.usage & PROPERTY_USAGE_GROUP:
				title = property.name
			elif property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.type == TYPE_FLOAT:
				# Made on the first slider, so the engine's own empty groups get no category.
				if title != "":
					section = _add_section(rows, title)
					title = ""
				_add_row(section, resource, property.name, defaults.get(property.name))


func _save(resources: Array[Resource]) -> void:
	_status.text = "Saved at %s" % Time.get_time_string_from_system()
	for resource: Resource in resources:
		var error: Error = ResourceSaver.save(resource)
		if error != OK:
			_status.text = "Save failed, see the log"
			push_error("Could not save %s: %s" % [resource.resource_path, error_string(error)])


## A category that starts closed; click its title to open it.
func _add_section(rows: VBoxContainer, title: String) -> VBoxContainer:
	var toggle: Button = Button.new()
	toggle.text = "+ " + title
	toggle.toggle_mode = true
	toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	toggle.focus_mode = Control.FOCUS_NONE
	rows.add_child(toggle)
	var section: VBoxContainer = VBoxContainer.new()
	section.visible = false
	rows.add_child(section)
	toggle.toggled.connect(
		func(open: bool) -> void:
			section.visible = open
			toggle.text = ("- " if open else "+ ") + title
	)
	return section


func _add_row(rows: VBoxContainer, resource: Resource, key: String, default: float) -> void:
	var value: float = resource.get(key)
	var label: Label = Label.new()
	label.text = "%s: %.2f" % [key, value]
	rows.add_child(label)
	var slider: HSlider = HSlider.new()
	# From the built-in default too, so saving a low value does not shrink the range.
	slider.max_value = maxf(1.0, maxf(default, value) * 3.0)
	# Some curves are negative.
	slider.min_value = minf(0.01, minf(default, value) * 3.0)
	slider.step = 0.01
	slider.value = value
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(
		func(v: float) -> void:
			resource.set(key, v)
			label.text = "%s: %.2f" % [key, v]
			_status.text = "Unsaved changes"
	)
	rows.add_child(slider)
