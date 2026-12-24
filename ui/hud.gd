class_name Hud
extends CanvasLayer
## Health and stamina bars, round score, messages and the debug overlay.

const HELP: String = (
	"WASD move  J/click light  K/E heavy, hold to charge  L/right click block  Shift dodge  "
	+ "Space jump, with attack to leap  Q lock\n"
	+ "1 overlay  2 hitboxes  3 sliders  4 opponent mode  5 your shield  6 their shield  7 no dying  "
	+ "P pause  I step  O slow-mo  M note  R restart"
)

var message: String = ""
var show_debug: bool = false

var _bars: Array[ProgressBar] = []
var _score: Label
var _message: Label
var _debug: Label
var _riposte: Label
var _riposte_bar: ProgressBar


func _ready() -> void:
	for side: int in 2:
		var x: float = 20.0 if side == 0 else 832.0
		_bars.append(_bar(Vector2(x, 20.0), Color.FIREBRICK))
		_bars.append(_bar(Vector2(x, 44.0), Color.SEA_GREEN))
	_score = _label(Vector2(540.0, 20.0))
	_message = _label(Vector2(440.0, 180.0))
	_message.add_theme_font_size_override("font_size", 28)
	_debug = _label(Vector2(20.0, 80.0))
	_riposte = _label(Vector2(441.0, 470.0))
	_riposte.add_theme_font_size_override("font_size", 32)
	# Shrinks as the window runs out.
	_riposte_bar = _bar(Vector2(426.0, 520.0), Color.GOLD)
	_label(Vector2(20.0, 596.0)).text = HELP


func _bar(at: Vector2, fill: Color) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	bar.add_theme_stylebox_override("fill", style)
	bar.show_percentage = false
	bar.step = 0.0
	bar.position = at
	bar.size = Vector2(300.0, 18.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	return bar


func _bar_fill(bar: ProgressBar) -> StyleBoxFlat:
	return bar.get_theme_stylebox("fill") as StyleBoxFlat


## Stamina spent slides off the bar instead of vanishing; what returns shows at once.
func _drain(bar: ProgressBar, value: float, seconds: float) -> void:
	var share: float = 1.0 - exp(-get_process_delta_time() / maxf(0.001, seconds))
	bar.value = value if value >= bar.value else lerpf(bar.value, value, share)


func _label(at: Vector2) -> Label:
	var label: Label = Label.new()
	label.position = at
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(label)
	return label


## "Ready" for the player's window, then who is countering while the swing lasts.
func _announce_riposte(fighters: Array[Fighter], window: float) -> void:
	var text: String = "RIPOSTE!  J / click" if window > 0.0 else ""
	var colour: Color = Color.GOLD
	for i: int in 2:
		var f: Fighter = fighters[i]
		if f.state == f.attack and f.attack.riposte:
			text = "COUNTER!" if i == 0 else "OPPONENT RIPOSTE!"
			colour = Color.GOLD if i == 0 else Color.ORANGE_RED
	_riposte.text = text
	_riposte.visible = text != ""
	_riposte.add_theme_color_override("font_color", colour)


## Takes the riposte's place on screen; a heavy is never a riposte.
func _show_charge(f: Fighter) -> void:
	if f.state != f.attack or not f.attack.charging:
		return
	var full: bool = f.attack.power() >= 1.0
	_riposte.text = "FULL CHARGE" if full else "CHARGING"
	_riposte.visible = true
	_riposte.add_theme_color_override(
		"font_color", Color.ROYAL_BLUE if full else Color.DEEP_SKY_BLUE
	)
	_riposte_bar.visible = true
	_riposte_bar.max_value = f.loadout.charge_max_time
	_riposte_bar.value = f.attack.charge
	_bar_fill(_riposte_bar).bg_color = Color.ROYAL_BLUE if full else Color.DEEP_SKY_BLUE


func refresh(duel: Node) -> void:
	var fighters: Array[Fighter] = [duel.get("player") as Fighter, duel.get("enemy") as Fighter]
	for i: int in 2:
		var f: Fighter = fighters[i]
		_bars[i * 2].max_value = f.tuning.max_health
		_bars[i * 2].value = f.health
		_bars[i * 2 + 1].max_value = f.tuning.max_stamina
		_drain(_bars[i * 2 + 1], f.stamina, f.tuning.stamina_drain_time)
	var wins: Array = duel.get("wins")
	var ai: AiController = duel.get("ai")
	var gear: Array[String] = []
	for f: Fighter in fighters:
		gear.append("sword + shield" if f.loadout.has_shield else "sword")
	_score.text = "You %d : %d Opponent\n%s  vs  %s" % [wins[0], wins[1], gear[0], gear[1]]
	if ai.mode != AiController.Mode.NORMAL:
		_score.text += "\nopponent: %s" % AiController.Mode.keys()[ai.mode]
	if not fighters[0].locked_on:
		_score.text += "\nfree camera: mouse or arrow keys"
	var window: float = fighters[0].riposte_left
	_announce_riposte(fighters, window)
	_riposte_bar.visible = window > 0.0
	_riposte_bar.max_value = fighters[0].tuning.riposte_window
	_riposte_bar.value = window
	_bar_fill(_riposte_bar).bg_color = Color.GOLD
	_show_charge(fighters[0])
	_message.text = message
	_debug.visible = show_debug
	if not show_debug:
		return
	var lines: PackedStringArray = []
	for f: Fighter in fighters:
		var note: String = " | riposte ready" if f.riposte_left > 0.0 else ""
		var values: Array = [f.name, f.state_name(), f.state.info(), f.health, f.stamina]
		values.append_array([f.regen_scale, note])
		lines.append("%s: %s %s | hp %.0f st %.0f regen x%.2f%s" % values)
	var dying: String = "  NO DYING" if fighters[0].immortal else ""
	lines.append(
		(
			"opponent: %s  seed %d  parried %.0f%%%s"
			% [AiController.Mode.keys()[ai.mode], ai.rng.seed, ai.parried_share * 100.0, dying]
		)
	)
	lines.append(
		(
			"paused: %s  speed x%.2f  fps %d"
			% [duel.get("paused"), Engine.time_scale, Engine.get_frames_per_second()]
		)
	)
	_debug.text = "\n".join(lines)
