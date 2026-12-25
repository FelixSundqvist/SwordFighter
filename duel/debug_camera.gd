class_name DebugCamera
extends Camera3D
## A camera for looking at a fight from anywhere. C steps through the views, H hides your body,
## F parks the free camera so that you can fight.
## Debug builds only.

enum View { GAME, FLY, AROUND_YOU, AROUND_THEM, YOUR_EYES }

const HELP: Dictionary[View, String] = {
	View.FLY: "free flight: WASD, E up, Q down, Shift faster, mouse looks. F to fight",
	View.AROUND_YOU: "around you: mouse turns, scroll comes closer",
	View.AROUND_THEM: "around the opponent: mouse turns, scroll comes closer",
	View.YOUR_EYES: "your eyes: mouse looks",
}
const FLY_SPEED: float = 4.0
## Height of the eyes above the feet.
const EYES: float = 1.75
## How far behind the fighter's middle the eyes view sits.
const EYES_BACK: float = 1.2

var view: View = View.GAME

## The free camera stays where it is and the keys go to the fighter.
var _parked: bool = false
var _hidden: bool = false
var _yaw: float = 0.0
var _pitch: float = 0.0
var _distance: float = 3.5
var _help: Label = Label.new()
var _player: Fighter
var _enemy: Fighter
var _game: Camera3D


func _ready() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	# Above the key help, clear of the bars.
	_help.anchor_top = 1.0
	_help.anchor_bottom = 1.0
	_help.offset_left = 20.0
	_help.offset_top = -110.0
	layer.add_child(_help)


func setup(player: Fighter, enemy: Fighter, game: Camera3D) -> void:
	_player = player
	_enemy = enemy
	_game = game


func active() -> bool:
	return view != View.GAME


## Flying takes over the movement keys, so the fighter is left alone.
func flying() -> bool:
	return view == View.FLY and not _parked


func next_view() -> void:
	view = ((view + 1) % View.size()) as View
	_parked = false
	_show_help()
	# The game camera must not turn with the mouse meanwhile: movement follows its yaw.
	_game.set_process_unhandled_input(not active())
	if not active():
		_hidden = false
		_show_body()
		_game.make_current()
		return
	if view == View.FLY:
		# Takes off from where the game camera is.
		global_transform = _game.global_transform
		_yaw = rotation.y
		_pitch = rotation.x
	elif view == View.YOUR_EYES:
		_yaw = 0.0
		_pitch = 0.0
	else:
		_yaw = _player.rotation.y + (PI if view == View.AROUND_THEM else 0.0)
		_pitch = -0.2
	_show_body()
	make_current()


func _unhandled_input(event: InputEvent) -> void:
	if not active():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_H:
		_hidden = not _hidden
		_show_body()
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F:
		if view == View.FLY:
			_parked = not _parked
			_show_help()
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	var still: bool = view == View.FLY and _parked
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not still:
		_turn(-motion.relative * DuelCamera.MOUSE_SPEED)
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = maxf(1.0, _distance - 0.3)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = minf(15.0, _distance + 0.3)


func _show_help() -> void:
	var text: String = "C: %s. H hides your body" % HELP[view] if active() else ""
	if _parked:
		text = "C: camera parked, you are fighting. F to fly again"
	_help.text = text


## Never in the way of your own eyes. The weapons stay, so a swing can still be seen.
func _show_body() -> void:
	(_player.get_node("Body") as Node3D).visible = not (_hidden or view == View.YOUR_EYES)


func _turn(amount: Vector2) -> void:
	_yaw += amount.x
	_pitch = clampf(_pitch + amount.y, -1.5, 1.5)


func _process(delta: float) -> void:
	# Keys typed into a note or a number box are not camera controls.
	if not active() or get_viewport().gui_get_focus_owner() != null:
		return
	# Slow motion slows the fight, not the one looking at it.
	var real: float = delta / Engine.time_scale
	var arrows: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if not (view == View.FLY and _parked):
		_turn(-arrows * DuelCamera.STICK_SPEED * real)
	if view == View.FLY:
		rotation = Vector3(_pitch, _yaw, 0.0)
		if _parked:
			return
		var move: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var rise: float = (
			float(Input.is_physical_key_pressed(KEY_E))
			- float(Input.is_physical_key_pressed(KEY_Q))
		)
		var fast: float = 3.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
		var step: Vector3 = basis * Vector3(move.x, 0.0, move.y) + Vector3.UP * rise
		position += step * FLY_SPEED * fast * real
	elif view == View.YOUR_EYES:
		rotation = Vector3(_pitch, _player.rotation.y + _yaw, 0.0)
		var behind: Vector3 = _player.global_basis.z * EYES_BACK
		global_position = _player.global_position + behind + Vector3.UP * EYES
	else:
		var target: Fighter = _enemy if view == View.AROUND_THEM else _player
		var back: Vector3 = Vector3(0.0, 0.0, _distance).rotated(Vector3.RIGHT, _pitch).rotated(
			Vector3.UP, _yaw
		)
		global_position = target.global_position + back + Vector3.UP
		look_at(target.global_position + Vector3.UP)
