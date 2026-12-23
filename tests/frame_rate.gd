extends SceneTree
## Plays one seeded fight and prints a fingerprint of every blow.
## tools/check.sh compares it across frame rates: drawing speed must not change a fight.

const TICKS: int = 120 * 30

var _blows: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.print_to_stdout = false
	var duel: Node = (load("res://duel/duel.tscn") as PackedScene).instantiate()
	root.add_child(duel)
	duel.connect("blow_resolved", _on_blow)
	duel.set("player_ai", AiController.new(7))
	duel.set("ai", AiController.new(8))
	for i: int in TICKS:
		await physics_frame
	Engine.print_to_stdout = true
	print("fingerprint %d %s" % [_blows.size(), "\n".join(_blows).md5_text()])
	duel.free()
	quit()


func _on_blow(attacker: Fighter, result: StringName) -> void:
	var line: Array = [attacker.name, result]
	for fighter: Fighter in [attacker, attacker.opponent]:
		line.append_array([fighter.clock, fighter.position, fighter.health, fighter.stamina])
	_blows.append(str(line))
