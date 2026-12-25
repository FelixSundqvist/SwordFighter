class_name DuelCamera
extends Camera3D
## Third-person camera: locked behind the player facing the opponent, or free orbit.

const MOUSE_SPEED: float = 0.004
const STICK_SPEED: float = 2.5

var yaw: float = 0.0
var pitch: float = -0.35

var _shake_strength: float = 0.0
var _shake_time: float = 0.0
var _shake_left: float = 0.0


func shake(strength: float, seconds: float) -> void:
	_shake_strength = strength
	_shake_time = seconds
	_shake_left = seconds


# Runs through hit-stop, and only offsets the picture, so aiming and movement are unaffected.
func _process(delta: float) -> void:
	_shake_left = maxf(0.0, _shake_left - delta)
	var amount: float = _shake_strength * _shake_left / maxf(_shake_time, 0.001)
	h_offset = amount * sin(_shake_left * 90.0)
	v_offset = amount * cos(_shake_left * 70.0)


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_orbit(-motion.relative * MOUSE_SPEED)


func _orbit(amount: Vector2) -> void:
	yaw += amount.x
	pitch = clampf(pitch + amount.y, -1.2, 0.2)


func follow(player: Fighter, foe: Fighter, delta: float) -> void:
	var t: Tuning = player.tuning
	if player.locked_on:
		var to: Vector3 = foe.position - player.position
		if Vector2(to.x, to.z).length() > 0.5:
			yaw = lerp_angle(yaw, atan2(-to.x, -to.z), minf(1.0, 8.0 * delta))
		# Over the right shoulder, so the player does not hide the opponent.
		position = (
			player.position
			+ Vector3(t.camera_shoulder, t.camera_height, t.camera_distance).rotated(
				Vector3.UP, yaw
			)
		)
		var aside: Vector3 = Vector3(t.camera_shoulder * 0.6, 1.0, 0.0).rotated(Vector3.UP, yaw)
		look_at(player.position.lerp(foe.position, 0.6) + aside)
	else:
		# The arrows turn the camera looked through, so not this one behind a debug view.
		if current:
			var arrows: Vector2 = Input.get_vector(
				"look_left", "look_right", "look_up", "look_down"
			)
			_orbit(-arrows * STICK_SPEED * delta)
		var back: Vector3 = (
			Vector3(0.0, 0.0, t.camera_distance)
			. rotated(Vector3.RIGHT, pitch)
			. rotated(Vector3.UP, yaw)
		)
		position = player.position + Vector3.UP * 1.4 + back
		look_at(player.position + Vector3.UP * 1.2)
