class_name Clash
extends CPUParticles3D
## Flash and sparks of a contact: white for a parry, orange for a block,
## red-orange for a hit, purple for a release. The sparks' shape tells the outcome too.

## A hit sprays on, a block stays as a puff at the guard, a parry or heavy hit opens a ring.
enum Shape { SPRAY, PUFF, RING }

var _left: float = 0.0
var _time: float = 1.0
var _size: float = 0.0
var _glow: StandardMaterial3D = StandardMaterial3D.new()
var _flash: MeshInstance3D = MeshInstance3D.new()
var _light: OmniLight3D = OmniLight3D.new()


func _ready() -> void:
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var streak: BoxMesh = BoxMesh.new()
	streak.size = Vector3(0.018, 0.2, 0.018)
	streak.material = _glow
	mesh = streak
	emitting = false
	one_shot = true
	explosiveness = 1.0
	amount = 28
	spread = 65.0
	particle_flag_align_y = true
	# Sparks shrink away instead of vanishing.
	scale_amount_curve = Curve.new()
	scale_amount_curve.add_point(Vector2(0.0, 1.0))
	scale_amount_curve.add_point(Vector2(1.0, 0.0))
	var ball: SphereMesh = SphereMesh.new()
	ball.material = _glow
	_flash.mesh = ball
	_flash.visible = false
	add_child(_flash)
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	add_child(_light)


## Sparks spray from between the two towards `toward`.
func burst(toward: Fighter, tint: Color, strength: float, shape: Shape = Shape.SPRAY) -> void:
	var guard: Vector3 = toward.opponent.position
	var at: Vector3 = guard.lerp(toward.position, 0.5) + Vector3.UP * 1.3
	var spray: Vector3 = (toward.position - guard).normalized() + Vector3.UP * 0.6
	flare(toward.tuning, at, spray, tint, strength, shape)


## A burst drawn over everything: the attacker's own body stands between the camera and the hit.
func hit(
	attacker: Fighter, tint: Color, strength: float, seconds: float, shape: Shape = Shape.SPRAY
) -> void:
	burst(attacker, tint, strength, shape)
	_glow.no_depth_test = true
	_time = maxf(0.01, seconds)
	_left = _time


func flare(
	t: Tuning, at: Vector3, spray: Vector3, tint: Color, strength: float, shape: Shape = Shape.SPRAY
) -> void:
	position = at
	_glow.no_depth_test = false
	direction = spray
	_glow.albedo_color = tint
	_light.light_color = _glow.albedo_color
	initial_velocity_min = t.spark_speed * strength * 0.3
	initial_velocity_max = t.spark_speed * strength
	lifetime = maxf(0.05, t.spark_time)
	_time = maxf(0.01, t.flash_time)
	_left = _time
	_size = t.flash_size * strength
	_shape_sparks(shape)
	_flash.global_basis = Basis()
	restart()


## A spray seen through the body it comes off.
func through(t: Tuning, at: Vector3, spray: Vector3, tint: Color, strength: float) -> void:
	flare(t, at, spray, tint, strength)
	_glow.no_depth_test = true


## Every value a shape changes is set for all of them, as the one emitter is reused.
func _shape_sparks(shape: Shape) -> void:
	basis = Basis()
	spread = 65.0
	flatness = 0.0
	gravity = Vector3(0.0, -9.8, 0.0)
	scale_amount_min = 1.0
	scale_amount_max = 1.0
	if shape == Shape.SPRAY:
		return
	# All the way round, in a flat disc.
	direction = Vector3.RIGHT
	spread = 180.0
	if shape == Shape.PUFF:
		flatness = 0.8
		initial_velocity_max *= 0.55
		initial_velocity_min = initial_velocity_max * 0.4
		lifetime *= 0.6
		# Thick: thin ones vanish against the body they are drawn over.
		scale_amount_min = 2.5
		scale_amount_max = 2.5
		return
	flatness = 1.0
	# One speed, so the streaks stay a circle.
	initial_velocity_min = initial_velocity_max * 0.7
	initial_velocity_max = initial_velocity_min
	gravity = Vector3.ZERO
	scale_amount_min = 1.8
	scale_amount_max = 1.8
	# The disc faces the camera, or it is seen edge on.
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		basis = Basis(Quaternion(Vector3.UP, position.direction_to(camera.global_position)))


func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	var strength: float = _left / _time
	_flash.visible = _left > 0.0
	# Wide and thin: a glint along the blades, not a ball of fire.
	_flash.scale = Vector3(1.0, 0.25, 1.0) * maxf(0.01, _size * strength)
	_light.light_energy = 4.0 * strength
