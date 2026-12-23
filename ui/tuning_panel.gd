class_name TuningPanel
extends CanvasLayer
## A slider for every number in the given resources. Changes apply at once.


func build(resources: Array[Resource]) -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.position = Vector2(790.0, 80.0)
	scroll.size = Vector2(350.0, 500.0)
	add_child(scroll)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for resource: Resource in resources:
		var header: Label = Label.new()
		header.text = "--- %s ---" % resource.resource_path.get_file().get_basename()
		rows.add_child(header)
		var defaults: Resource = (resource.get_script() as GDScript).new()
		for property: Dictionary in resource.get_property_list():
			if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.type == TYPE_FLOAT:
				_add_row(rows, resource, property.name, defaults.get(property.name))
	var save: Button = Button.new()
	save.text = "Save to files"
	save.focus_mode = Control.FOCUS_NONE
	save.pressed.connect(
		func() -> void:
			for resource: Resource in resources:
				var error: Error = ResourceSaver.save(resource)
				if error != OK:
					push_error(
						"Could not save %s: %s" % [resource.resource_path, error_string(error)]
					)
	)
	rows.add_child(save)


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
	)
	rows.add_child(slider)
