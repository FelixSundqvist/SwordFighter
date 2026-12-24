class_name Dust
extends CPUParticles3D
## A low ring of dust off the floor where weight comes down.

var _look: StandardMaterial3D = StandardMaterial3D.new()


func _ready() -> void:
	_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_look.vertex_color_use_as_albedo = true
	var ball: SphereMesh = SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = _look
	mesh = ball
	emitting = false
	one_shot = true
	explosiveness = 1.0
	amount = 24
	# Flat and all round: along the floor, never up in front of a wind-up.
	direction = Vector3.RIGHT
	spread = 180.0
	flatness = 1.0
	gravity = Vector3(0.0, 0.3, 0.0)
	color_ramp = Gradient.new()
	color_ramp.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.8), Color(1.0, 1.0, 1.0, 0.0)])


func puff(t: Tuning, at: Vector3, strength: float) -> void:
	position = Vector3(at.x, 0.1, at.z)
	_look.albedo_color = t.dust_color
	initial_velocity_min = t.dust_speed * strength * 0.5
	initial_velocity_max = t.dust_speed * strength
	damping_min = initial_velocity_max
	damping_max = initial_velocity_max * 2.0
	scale_amount_min = t.dust_size * strength * 0.5
	scale_amount_max = t.dust_size * strength
	lifetime = maxf(0.05, t.dust_time)
	restart()
