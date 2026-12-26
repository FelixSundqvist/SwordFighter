class_name LoadoutBase
extends RefCounted
## Shared values for every loadout: one follows the base for each number it does not set itself.
## A loadout's file holds only what it sets, so a change to the base reaches the others.

var base: Loadout

var _defaults: Loadout = Loadout.new()
## For each loadout, the names of the values it sets itself.
var _own: Dictionary[Loadout, Dictionary] = {}


func _init(shared: Loadout, loadouts: Array) -> void:
	base = shared
	for loadout: Loadout in loadouts:
		# Read from the file: in memory it may already hold the base's values.
		var file: Loadout = loadout
		if FileAccess.file_exists(loadout.resource_path):
			file = ResourceLoader.load(loadout.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
		var own: Dictionary = {}
		for name: String in _names():
			if file.get(name) != _defaults.get(name):
				own[name] = true
			else:
				loadout.set(name, base.get(name))
		_own[loadout] = own


func follows(resource: Resource, name: String) -> bool:
	var loadout: Loadout = resource as Loadout
	return _own.has(loadout) and not _own[loadout].has(name)


## Call after a value was changed by hand.
func edited(resource: Resource, name: String) -> void:
	if resource == base:
		for follower: Loadout in _own:
			if follows(follower, name):
				follower.set(name, base.get(name))
		return
	var loadout: Loadout = resource as Loadout
	if not _own.has(loadout):
		return
	# Set back to the base's value, it follows the base again.
	if loadout.get(name) == base.get(name):
		_own[loadout].erase(name)
	else:
		_own[loadout][name] = true


## Takes the base's values out before the files are written. Call restore() after.
func strip() -> void:
	for loadout: Loadout in _own:
		for name: String in _names():
			if follows(loadout, name):
				loadout.set(name, _defaults.get(name))
			# shortcut: a value equal to the script's default is not written, so it cannot differ
			# from the base after a restart; store the names set, if that is ever wanted.
			elif loadout.get(name) == _defaults.get(name) and base.get(name) != loadout.get(name):
				push_warning("%s %s will follow the base next time" % [loadout.title, name])


func restore() -> void:
	for loadout: Loadout in _own:
		for name: String in _names():
			if follows(loadout, name):
				loadout.set(name, base.get(name))


## The values the tuning menu has rows for: what a loadout is, such as its model, is its own.
func _names() -> Array[String]:
	var found: Array[String] = []
	for property: Dictionary in _defaults.get_property_list():
		if (
			property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE
			and property.type in [TYPE_FLOAT, TYPE_COLOR, TYPE_VECTOR2, TYPE_VECTOR3]
		):
			found.append(property.name)
	return found
