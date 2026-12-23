class_name DuelCamera
extends Camera3D
## Third-person camera: locked behind the player facing the opponent, or free orbit.

const MOUSE_SPEED: float = 0.004
const STICK_SPEED: float = 2.5

var yaw: float = 0.0
var pitch: float = -0.35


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
		_orbit(
			(
				-Input.get_vector("look_left", "look_right", "look_up", "look_down")
				* STICK_SPEED
				* delta
			)
		)
		var back: Vector3 = (
			Vector3(0.0, 0.0, t.camera_distance)
			. rotated(Vector3.RIGHT, pitch)
			. rotated(Vector3.UP, yaw)
		)
		position = player.position + Vector3.UP * 1.4 + back
		look_at(player.position + Vector3.UP * 1.2)
