class_name Clash
extends CPUParticles3D
## Flash and sparks of a contact: white for a parry, orange for a block, purple for a release.

const TINT: Color = Color(1.0, 0.97, 0.88)
const BLOCK_TINT: Color = Color(1.0, 0.65, 0.25)
## The colour family of the open states it ends.
const RELEASE_TINT: Color = Color(0.85, 0.45, 1.0)
## A heavy strike reaching full charge.
const CHARGE_TINT: Color = Color(0.25, 0.45, 1.0)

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
func burst(toward: Fighter, tint: Color, strength: float) -> void:
	var guard: Vector3 = toward.opponent.position
	var at: Vector3 = guard.lerp(toward.position, 0.5) + Vector3.UP * 1.3
	var spray: Vector3 = (toward.position - guard).normalized() + Vector3.UP * 0.6
	flare(toward.tuning, at, spray, tint, strength)


func flare(t: Tuning, at: Vector3, spray: Vector3, tint: Color, strength: float) -> void:
	position = at
	direction = spray
	_glow.albedo_color = tint
	_light.light_color = _glow.albedo_color
	initial_velocity_min = t.spark_speed * strength * 0.3
	initial_velocity_max = t.spark_speed * strength
	lifetime = maxf(0.05, t.spark_time)
	_time = maxf(0.01, t.flash_time)
	_left = _time
	_size = t.flash_size * strength
	restart()


func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	var strength: float = _left / _time
	_flash.visible = _left > 0.0
	# Wide and thin: a glint along the blades, not a ball of fire.
	_flash.scale = Vector3(1.0, 0.25, 1.0) * maxf(0.01, _size * strength)
	_light.light_energy = 4.0 * strength
