class_name FighterView
extends Node3D
## Draws a fighter: poses, the blade's path, floating words and glow. The rules never wait on it.

const RIPOSTE_GLOW: Material = preload("res://fighter/riposte_glow.tres")
const WALKS: AnimationLibrary = preload(
	"res://assets/kaykit_character_animations/rig_medium_movement_basic.glb"
)
const STEPS: AnimationLibrary = preload(
	"res://assets/kaykit_character_animations/rig_medium_movement_advanced.glb"
)
const MELEE: AnimationLibrary = preload(
	"res://assets/kaykit_character_animations/rig_medium_combat_melee.glb"
)
const CUT: StringName = &"Melee_1H_Attack_Slice_Diagonal"
const HEAVY: StringName = &"Melee_1H_Attack_Slice_Horizontal"
const LEAP: StringName = &"Melee_1H_Attack_Jump_Chop"
const JUMP: StringName = &"Jump_Full_Short"
## Moments in each attack clip, in seconds: start, drawn back, at the blow, followed through, end.
const CUT_TIMES: Array[float] = [0.0, 0.3, 0.43, 0.55, 1.0]
const HEAVY_TIMES: Array[float] = [0.0, 0.2, 0.27, 0.4, 1.0]
## From the push off the floor to the crouch it lands in. The clip never stands up.
const LEAP_TIMES: Array[float] = [0.2, 0.55, 0.71, 0.8, 1.0]
## Moments in the jump clip: pushing off, touching down, standing again.
const JUMP_TIMES: Array[float] = [0.27, 0.64, 1.1]
## Part of a clip that falls on its back, and of one that falls on its face.
const FALL_BACK: Vector2 = Vector2(0.0, 0.6)
const FALL_FORWARD: Vector2 = Vector2(1.3, 1.8)
## The same clip doubles over before it falls: least and most bent. The breath goes between them.
const BENT: Vector2 = Vector2(0.55, 0.9)
## Seconds before the end of a leap in which the fighter stands up.
const LEAP_RISE: float = 0.2
## Degrees the blade is raised at the top of a leap's wind-up.
const LEAP_PITCH: float = 110.0
## For each movement clip, the ground speed at which its feet look planted when played as made.
const STRIDES: Dictionary[StringName, float] = {
	&"walk/Walking_A": 2.0,
	&"walk/Running_A": 4.5,
	&"step/Walking_Backwards": 2.5,
	&"step/Running_Strafe_Left": 4.5,
	&"step/Running_Strafe_Right": 4.5,
}

## Where the state word floats. Low for the player, whose head is in front of the opponent.
var label_height: float = 2.3

var _model: PackedScene
var _player: AnimationPlayer
## The fighter's clock at the last frame: the body moves by it, so it freezes when they do.
var _clock: float = 0.0
## Where the left hand goes: the shield's grip, or the hilt behind the right hand.
var _left_grip: Marker3D = Marker3D.new()
var _arms: Array[TwoBoneIK3D] = []
var _level_head: LevelHead = LevelHead.new()
var _word: Label3D
var _event: Label3D
var _event_left: float = 0.0
var _lift: float = 0.0
## How far the sword hand is raised for a leap.
var _leap_grip: Vector3 = Vector3.ZERO
## Degrees the sword is turned about its length: 90 has the edge down, 0 and 180 to a side.
var _roll: float = 90.0
var _sunk: float = 0.0
var _tilt: float = 0.0
var _kick: float = 0.0
## How far the sword has moved into the guard across the body, 0 to 1.
var _guard: float = 0.0
## How far the sword is in the loadout's resting stance, 0 to 1. None at the hit, to match reach.
var _stance: float = 1.0
## Sword yaw and pitch of the current pose, before it sags.
var _aim: Vector2 = Vector2.ZERO
## Added to the aim while open, as (yaw, pitch): blended on its own, so a cut never pops out of it.
var _sag: Vector2 = Vector2.ZERO
## What a slanted cut adds, as (hands right, hands up, blade raised in degrees).
var _cut: Vector3 = Vector3.ZERO
var _material: StandardMaterial3D = StandardMaterial3D.new()
var _charge_glow: StandardMaterial3D = StandardMaterial3D.new()
var _charge_light: OmniLight3D = OmniLight3D.new()

@onready var fighter: Fighter = get_parent()
@onready var _body: Node3D = $"../Body"
@onready var _sword: Node3D = $"../SwordPivot"
@onready var _sword_height: float = _sword.position.y
@onready var _wrist: Node3D = $"../SwordPivot/Wrist"
@onready var _blade: MeshInstance3D = $"../SwordPivot/Wrist/Blade"
@onready var _hilt: MeshInstance3D = $"../SwordPivot/Wrist/Hilt"
@onready var _shield: Node3D = $"../Shield"
@onready var _hitbox: MeshInstance3D = $"../Hitbox"


func _ready() -> void:
	# Before the fighter's own _ready, so nothing here may read what it sets there.
	var model: Node = get_node("../Body/Model")
	# One plain colour, which the state tints.
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		part.material_override = _material
	_player = model.get_node("AnimationPlayer")
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_player.add_animation_library(&"walk", WALKS)
	_player.add_animation_library(&"step", STEPS)
	_player.add_animation_library(&"cut", MELEE)
	var mirror: AnimationLibrary = AnimationLibrary.new()
	for swing: StringName in [CUT, HEAVY]:
		mirror.add_animation(swing, _mirrored(MELEE.get_animation(swing)))
	_player.add_animation_library(&"mirror", mirror)
	var dodges: AnimationLibrary = AnimationLibrary.new()
	for way: StringName in [&"Dodge_Forward", &"Dodge_Backward", &"Dodge_Left", &"Dodge_Right"]:
		dodges.add_animation(way, _in_place(STEPS.get_animation(way)))
	_player.add_animation_library(&"dodge", dodges)
	var skeleton: Skeleton3D = model.get_node("Rig_Medium/Skeleton3D")
	var airborne: AnimationLibrary = AnimationLibrary.new()
	airborne.add_animation(LEAP, _grounded(&"cut/" + LEAP, skeleton))
	airborne.add_animation(JUMP, _grounded(&"walk/" + JUMP, skeleton))
	_player.add_animation_library(&"air", airborne)
	var falls: AnimationLibrary = AnimationLibrary.new()
	for way: StringName in [&"Death_A", &"Death_B"]:
		falls.add_animation(way, _in_place(_player.get_animation(way)))
	_player.add_animation_library(&"fall", falls)
	for clip: StringName in STRIDES.keys() + [&"Idle_A"]:
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_player.play(&"Idle_A")
	_player.advance(0.0)
	_wrist.add_child(Marker3D.new())
	add_child(_left_grip)
	skeleton.add_child(_level_head)
	_level_head.setup(fighter)
	_arms = [
		_reach(skeleton, "r", _wrist.get_child(-1), 1.0),
		_reach(skeleton, "l", _left_grip, -1.0),
	]
	_charge_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_charge_light.omni_range = 4.0
	_charge_light.position.z = -0.8
	_charge_light.visible = false
	_wrist.add_child(_charge_light)
	_word = _floating_label(64)
	_event = _floating_label(80)


## Bends an arm so its hand holds the target, elbow out to `side` and back.
func _reach(skeleton: Skeleton3D, arm: String, target: Node3D, side: float) -> TwoBoneIK3D:
	var elbow: Marker3D = Marker3D.new()
	elbow.position = Vector3(0.9 * side, -0.2, 0.5)
	_body.add_child(elbow)
	var ik: TwoBoneIK3D = TwoBoneIK3D.new()
	skeleton.add_child(ik)
	ik.setting_count = 1
	ik.set_root_bone_name(0, "upperarm." + arm)
	ik.set_middle_bone_name(0, "lowerarm." + arm)
	ik.set_end_bone_name(0, "handslot." + arm)
	ik.set_target_node(0, ik.get_path_to(target))
	ik.set_pole_node(0, ik.get_path_to(elbow))
	return ik


func _floating_label(font_size: int) -> Label3D:
	var label: Label3D = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = font_size
	label.outline_size = 20
	label.visible = OS.is_debug_build()
	add_child(label)
	return label


## Shows what just happened to this fighter, briefly.
func show_event(text: String, tint: Color) -> void:
	_event.text = text
	_event.modulate = tint
	_event_left = 0.9


func _draw_labels(delta: float) -> void:
	var word: String = StateLook.word(fighter)
	_word.text = word
	_word.modulate = StateLook.COLORS.get(word, Color.WHITE)
	_word.position.y = label_height
	_event_left = maxf(0.0, _event_left - delta)
	_event.modulate.a = minf(1.0, _event_left / 0.3)
	_event.outline_modulate.a = _event.modulate.a
	# Rises as it fades.
	_event.position.y = label_height + 0.8 - 0.4 * _event_left


func _process(delta: float) -> void:
	_pose(delta)
	_animate()
	_draw_labels(delta)
	_draw_hitbox()


func _animate() -> void:
	var passed: float = maxf(0.0, fighter.clock - _clock)
	_clock = fighter.clock
	if not _play_state():
		_play_movement(passed)


## Plays the clip of a state that has its own, timed to it. False if it has none.
func _play_state() -> bool:
	match fighter.state:
		fighter.attack:
			return _play_attack()
		fighter.dodge:
			_play_at(_dodge_clip(), fighter.dodge.time / fighter.loadout.dodge_time)
		fighter.stagger:
			var flinch: StaggerState = fighter.stagger
			var done: float = flinch.time / maxf(0.01, flinch.time + flinch.left)
			# The bigger reel for a parry, a guard break or a release.
			_play_at(&"Hit_B" if flinch.long else &"Hit_A", done)
		fighter.jump:
			var up: float = fighter.loadout.jump_time
			var moments: Array[float] = [0.0, up, up + fighter.loadout.jump_landing]
			_seek(&"air/" + JUMP, _matched(fighter.jump.time, moments, JUMP_TIMES))
		fighter.exhausted:
			_seek(&"Death_B", lerpf(BENT.x, BENT.y, _breath()))
		fighter.dead:
			var forward: bool = fighter.recoil.degrees < 0.0
			var part: Vector2 = FALL_FORWARD if forward else FALL_BACK
			var clip: StringName = &"fall/Death_B" if forward else &"fall/Death_A"
			_seek(clip, lerpf(part.x, part.y, fighter.dead.fallen()))
		_:
			return false
	return true


## Walks, runs or stands, by how the fighter is moving over the floor.
func _play_movement(passed: float) -> void:
	var local: Vector3 = fighter.global_basis.inverse() * fighter.velocity
	var speed: float = Vector2(local.x, local.z).length()
	var clip: StringName = &"Idle_A"
	if speed > 0.3:
		# Sideways only when clearly so, or a diagonal would flicker between two clips.
		if absf(local.x) > 1.2 * absf(local.z):
			clip = &"step/Running_Strafe_Left" if local.x < 0.0 else &"step/Running_Strafe_Right"
		elif local.z > 0.0:
			clip = &"step/Walking_Backwards"
		else:
			clip = &"walk/Running_A" if speed > 2.5 else &"walk/Walking_A"
	if _player.assigned_animation != clip:
		_player.play(clip, 0.15)
	_player.advance(passed * (speed / STRIDES[clip] if STRIDES.has(clip) else 1.0))


## Which way the dodge goes, as seen by the one dodging.
func _dodge_clip() -> StringName:
	var local: Vector3 = fighter.global_basis.inverse() * fighter.dodge.direction
	if absf(local.x) > absf(local.z):
		return &"dodge/Dodge_Left" if local.x < 0.0 else &"dodge/Dodge_Right"
	return &"dodge/Dodge_Backward" if local.z > 0.0 else &"dodge/Dodge_Forward"


## Shows `clip` at a share of its length, 0 to 1, so it lasts exactly as long as our state.
func _play_at(clip: StringName, share: float) -> void:
	_seek(clip, clampf(share, 0.0, 1.0) * _player.get_animation(clip).length)


## `blend` is in seconds of the clip, so a clip played fast needs more.
func _seek(clip: StringName, at: float, blend: float = 0.08) -> void:
	if _player.assigned_animation != clip:
		# Straight to the moment, or advancing there would use up the blend.
		_player.play(clip, blend)
		_player.seek(at, true)
	elif at < _player.current_animation_position:
		_player.seek(at, true)
	else:
		_player.advance(at - _player.current_animation_position)


## The body of a swing, stretched so the clip's blow falls on ours. A charge holds it drawn back.
## False once a landed leap stands up, and while a charge creeps.
func _play_attack() -> bool:
	var swing: AttackState = fighter.attack
	# A charge that creeps forward walks, or the fighter would slide.
	if swing.charging and Vector2(fighter.velocity.x, fighter.velocity.z).length() > 0.3:
		return false
	var hit: float = swing.windup()
	var through: float = hit + fighter.loadout.follow_time
	var end: float = maxf(through + 0.01, hit + swing.active() + swing.recovery())
	var moments: Array[float] = [0.0, swing.swing_start(), hit, through, end]
	if swing.leap:
		if swing.time > hit and swing.left() < LEAP_RISE:
			return false
		_seek(&"air/" + LEAP, _matched(swing.time, moments, LEAP_TIMES), 0.2)
		return true
	var from: StringName = &"cut/" if _swing_side() > 0.0 else &"mirror/"
	var times: Array[float] = HEAVY_TIMES if swing.heavy else CUT_TIMES
	_seek(from + (HEAVY if swing.heavy else CUT), _matched(swing.time, moments, times))
	return true


## Where a clip should be at `time`, so that each of our moments falls on the clip's own.
static func _matched(time: float, moments: Array[float], clip: Array[float]) -> float:
	for i: int in range(1, moments.size()):
		if time < moments[i]:
			return remap(time, moments[i - 1], moments[i], clip[i - 1], clip[i])
	return clip[-1]


## How far into a heave an exhausted fighter is, 0 to 1 and back with each breath.
func _breath() -> float:
	return 0.5 - 0.5 * cos(TAU * fighter.tuning.exhausted_breath_rate * fighter.exhausted.time)


## The clip in place and with its lowest foot kept on the floor: the game does the jumping.
func _grounded(clip: StringName, skeleton: Skeleton3D) -> Animation:
	var out: Animation = _in_place(_player.get_animation(clip))
	var hips: int = out.find_track(^"Rig_Medium/Skeleton3D:hips", Animation.TYPE_POSITION_3D)
	var feet: Array[int] = []
	var floor_height: float = INF
	for bone: String in ["foot.l", "foot.r", "toes.l", "toes.r"]:
		feet.append(skeleton.find_bone(bone))
		floor_height = minf(floor_height, skeleton.get_bone_global_rest(feet[-1]).origin.y)
	_player.play(clip)
	for key: int in out.track_get_key_count(hips):
		_player.seek(out.track_get_key_time(hips, key), true)
		var lowest: float = INF
		for foot: int in feet:
			lowest = minf(lowest, skeleton.get_bone_global_pose(foot).origin.y)
		var place: Vector3 = out.track_get_key_value(hips, key)
		place.y -= maxf(0.0, lowest - floor_height)
		out.track_set_key_value(hips, key, place)
	return out


## The clip without its travel over the floor: only the game moves a fighter, and its weapons.
static func _in_place(clip: Animation) -> Animation:
	var out: Animation = clip.duplicate(true)
	for track: int in out.get_track_count():
		var bone: String = String(out.track_get_path(track)).get_slice(":", 1)
		if out.track_get_type(track) != Animation.TYPE_POSITION_3D or not bone in ["root", "hips"]:
			continue
		var start: Vector3 = out.track_get_key_value(track, 0)
		for key: int in out.track_get_key_count(track):
			var place: Vector3 = out.track_get_key_value(track, key)
			out.track_set_key_value(track, key, Vector3(start.x, place.y, start.z))
	return out


## The clip with left and right swapped.
static func _mirrored(clip: Animation) -> Animation:
	var out: Animation = clip.duplicate(true)
	for track: int in out.get_track_count():
		var path: String = String(out.track_get_path(track))
		if path.ends_with(".l"):
			out.track_set_path(track, NodePath(path.trim_suffix(".l") + ".r"))
		elif path.ends_with(".r"):
			out.track_set_path(track, NodePath(path.trim_suffix(".r") + ".l"))
		for key: int in out.track_get_key_count(track):
			if out.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				var turn: Quaternion = out.track_get_key_value(track, key)
				var flipped: Quaternion = Quaternion(turn.x, -turn.y, -turn.z, turn.w)
				out.track_set_key_value(track, key, flipped)
			elif out.track_get_type(track) == Animation.TYPE_POSITION_3D:
				var place: Vector3 = out.track_get_key_value(track, key)
				out.track_set_key_value(track, key, place * Vector3(-1, 1, 1))
	return out


func _pose(delta: float) -> void:
	# The swing is followed exactly; changes between states are blended so nothing pops.
	var blend: float = 1.0 if fighter.state == fighter.attack else 1.0 - exp(-25.0 * delta)
	var height: float = fighter.jump.height() if fighter.state == fighter.jump else 0.0
	if fighter.state == fighter.attack:
		height = fighter.attack.height()
	var fallen: float = 0.0
	if fighter.state == fighter.dead:
		fallen = fighter.dead.fallen()
		height = fighter.dead.height()
	_lift = lerpf(_lift, height, 1.0 if fighter.state == fighter.jump else blend)
	var angle: float = fighter.loadout.rest_angle
	var lean: float = 0.0
	var squash: float = 1.0
	if fighter.state == fighter.attack:
		var pose: Vector2 = swing_pose()
		if fighter.attack.leap:
			var dive: float = (
				-20.0 * clampf(fighter.attack.time / fighter.attack.windup(), 0.0, 1.0)
			)
			pose = Vector2(0.0, dive * (1.0 - fighter.attack.settled()))
		angle = pose.x
		lean = pose.y
		var drawn: float = _charge_shown()
		if drawn > 0.0:
			# Drawn further back the longer it is held, trembling once full.
			var shiver: float = 3.0 * sin(fighter.clock * 70.0 + fighter.attack.charge * 70.0)
			angle -= 35.0 * drawn * _swing_side()
			angle += shiver if fighter.attack.power() >= 1.0 else 0.0
			lean += 8.0 * drawn
	elif fighter.state == fighter.exhausted:
		# Bent over and heaving until the breath is back.
		lean = -fighter.tuning.exhausted_lean
		squash = 1.0 - fighter.tuning.exhausted_breath * _breath()
	elif fighter.state == fighter.stagger and fighter.bounce > 0.0:
		# Parried: the sword stays knocked away.
		angle = fighter.bounce
	# Gold from the moment a riposte is ready until the counter is over.
	var gold: bool = (
		fighter.riposte_left > 0.0 or (fighter.state == fighter.attack and fighter.attack.riposte)
	)
	_blade.material_override = RIPOSTE_GLOW if gold else null
	# A thicker blade reads from behind, where the colour alone was missed.
	var thick: float = fighter.loadout.blade_thickness * (2.5 if gold else 1.0)
	# The tip ends at the reach, so a blow that lands is seen to touch.
	_show_model()
	var length: float = fighter.loadout.reach + _wrist.position.z
	_blade.scale = Vector3(thick, thick, length / _blade.mesh.get_aabb().size.z)
	_blade.position.z = -length / 2.0
	_pose_charge(thick)
	# The edge leads: down at rest and in a leap, to the side it is going in a cut.
	var edge: float = 90.0
	var swing: AttackState = fighter.attack
	if fighter.state == swing and not swing.leap:
		if swing.time < swing.windup() + fighter.loadout.follow_time:
			edge += 90.0 * _swing_side()
	_roll = lerpf(_roll, edge, 1.0 - exp(-25.0 * delta))
	_blade.rotation_degrees.z = _roll
	_hilt.rotation_degrees.z = _roll
	# Nearly the full colour: the word above says who does what.
	_material.albedo_color = fighter.color.lerp(
		StateLook.COLORS.get(StateLook.word(fighter), fighter.color), 0.85
	)
	fighter.flash_left = maxf(0.0, fighter.flash_left - delta)
	_material.emission_enabled = fighter.flash_left > 0.0
	_material.emission = Color.WHITE
	_shield.visible = fighter.loadout.has_shield
	# Negative yaw is the right-hand side when facing -Z.
	# Without a shield the blade is the guard: hands low on the right, blade up across the body.
	var crossed: bool = fighter.state == fighter.block and not fighter.loadout.has_shield
	_guard = lerpf(_guard, 1.0 if crossed else 0.0, 1.0 - exp(-25.0 * delta))
	var yaw: float = 90.0 if crossed else -angle
	_aim.x = lerpf(_aim.x, yaw, blend)
	var raised: float = (
		_leap_pitch() if fighter.state == fighter.attack and fighter.attack.leap else 0.0
	)
	# The hand goes up with the blade and is back where it rests by the blow.
	var overhead: float = clampf(raised / LEAP_PITCH, 0.0, 1.0)
	_leap_grip = _leap_grip.lerp(fighter.loadout.leap_grip * overhead, blend)
	if crossed:
		raised = 30.0
	# A bounce outlives its swing, so it only counts while parried.
	var parried: bool = fighter.state == fighter.stagger and fighter.bounce > 0.0
	var open: bool = parried or _open_sag() != Vector2.ZERO
	var rest: float = 0.0 if crossed or open or fighter.state == fighter.dead else _rest_share()
	_stance = lerpf(_stance, rest, 1.0 - exp(-25.0 * delta))
	_aim.y = lerpf(_aim.y, raised, blend)
	_sag = _sag.lerp(_open_sag(), 1.0 - exp(-25.0 * delta))
	# Followed exactly once the strike is on its way; blended before, as a chain changes sides.
	var striking: bool = _attacking() and fighter.attack.time >= fighter.attack.swing_start()
	_cut = _cut.lerp(_slant(), 1.0 if striking else 1.0 - exp(-30.0 * delta))
	_sword.rotation_degrees.y = _aim.x + _sag.x
	_sword.rotation_degrees.x = _aim.y + _sag.y + fighter.loadout.rest_pitch * _stance + _cut.z
	_sunk = lerpf(_sunk, fighter.attack.crouch() if fighter.state == fighter.attack else 0.0, blend)
	var offset: Vector3 = fighter.loadout.rest_offset * _stance + _leap_grip
	_sword.position.x = 0.75 * _guard + offset.x + _cut.x
	_sword.position.y = (_sword_height + offset.y + _cut.y + _lift - 0.25 * _sunk - 0.35 * _guard)
	# The sword lands with the body.
	_sword.position.y = lerpf(_sword.position.y, 0.1 + _lift, fallen)
	_tilt = lerpf(_tilt, lean, blend)
	_kick = lerpf(_kick, fighter.recoil.left(fighter.clock), 1.0 - exp(-50.0 * delta))
	# Tips over the feet, taking the sword and shield along.
	var tip: float = sin(deg_to_rad(_kick))
	_sword.position.z = _sword_height * tip - 0.55 * _guard + offset.z
	_wrist.rotation_degrees.y = -whip() if fighter.state == fighter.attack else 0.0
	_body.rotation_degrees.x = _tilt + _kick
	_body.scale.y = lerpf(_body.scale.y, squash, blend)
	_body.position.y = 0.9 * _body.scale.y + _lift
	_body.position.z = 0.9 * tip
	_pose_shield(fallen, tip)
	_hold(fallen)


## Takes the loadout's meshes, again whenever it changes.
func _show_model() -> void:
	if fighter.loadout.model == _model:
		return
	_model = fighter.loadout.model
	var parts: Node = _model.instantiate()
	_blade.mesh = (parts.get_node("Blade") as MeshInstance3D).mesh
	_hilt.mesh = (parts.get_node("Hilt") as MeshInstance3D).mesh
	parts.free()


func _attacking() -> bool:
	return fighter.state == fighter.attack


## 1 at rest, falling to 0 as a swing comes in and back to 1 as it recovers.
func _rest_share() -> float:
	if not _attacking():
		return 1.0
	var hit: float = fighter.attack.windup()
	if fighter.attack.time < hit:
		# A chain or riposte starts from a blade already up. Anything else rises all the way to the
		# hit, so the guard flows into the draw instead of lifting first.
		if fighter.attack.chained > 0 or fighter.attack.riposte:
			return 0.0
		return 1.0 - smoothstep(0.0, hit, fighter.attack.time)
	var done: float = hit + fighter.attack.active() + fighter.attack.recovery()
	return smoothstep(hit + fighter.loadout.follow_time, done, fighter.attack.time)


## How much of the charge is on show: all of it while held, gone by the time it lands.
func _charge_shown() -> float:
	if fighter.state != fighter.attack or fighter.attack.charge <= 0.0:
		return 0.0
	var to_go: float = (
		(fighter.attack.windup() - fighter.attack.time) / maxf(0.01, fighter.loadout.swing_time)
	)
	return fighter.attack.power() * clampf(to_go, 0.0, 1.0)


## The blade glows from light to deep blue and swells; once full it flickers white.
func _pose_charge(thick: float) -> void:
	var shown: float = _charge_shown()
	_charge_light.visible = shown > 0.0
	if shown <= 0.0:
		return
	var tint: Color = fighter.tuning.charge_glow_from.lerp(fighter.tuning.charge_glow_to, shown)
	# Counted in charge, not clock time, so it flickers at the same rate at any speed.
	if fighter.attack.power() >= 1.0 and fmod(fighter.attack.charge, 0.16) < 0.08:
		tint = Color.WHITE
	_charge_glow.albedo_color = tint
	_charge_light.light_color = tint
	_charge_light.light_energy = 3.0 * shown
	_blade.material_override = _charge_glow
	_blade.scale.x = thick + 1.5 * shown
	_blade.scale.y = _blade.scale.x


## Held at the left side, brought to the front while blocking. Sinks and falls with the body.
func _pose_shield(fallen: float, tip: float) -> void:
	var blocking: bool = fighter.state == fighter.block
	var held: Vector3 = Vector3(0.0, 1.0, -0.5) if blocking else fighter.loadout.shield_rest
	_shield.rotation_degrees.y = 0.0 if blocking else fighter.loadout.shield_rest_yaw
	var height: float = held.y * _body.scale.y - 0.25 * _sunk + _lift
	_shield.position = Vector3(held.x, lerpf(height, 0.05 + _lift, fallen), held.z + height * tip)
	_shield.rotation_degrees.x = -90.0 * fallen


## The hands follow the weapons, never the other way: what is drawn must match the rules.
func _hold(fallen: float) -> void:
	_left_grip.global_position = (
		_shield.to_global(Vector3(0.0, 0.0, 0.09))
		if fighter.loadout.has_shield
		else _wrist.to_global(Vector3(0.0, 0.0, 0.14))
	)
	# A fallen fighter has let go.
	for arm: TwoBoneIK3D in _arms:
		arm.influence = 1.0 - fallen
	_level_head.influence = 1.0 - fallen


## How far the sword drops from its aim when its owner cannot use it.
func _open_sag() -> Vector2:
	if fighter.state == fighter.exhausted:
		# The tip rests on the ground.
		return Vector2(-45.0, -37.0)
	# A parried blade is already knocked away.
	if fighter.state == fighter.stagger and fighter.bounce == 0.0:
		return Vector2(-80.0, -35.0)
	return Vector2.ZERO


## Where the blade is mid-swing: angle including the wrist, and body lean.
func blade_pose() -> Vector2:
	return swing_pose() + Vector2(whip(), 0.0)


## Where the sword and body are now, as (angle, lean): a counter cuts from there.
func aim() -> Vector2:
	return Vector2(-_sword.rotation_degrees.y, _body.rotation_degrees.x)


## Sword angle (x) and body lean (y): pull back, snap into the hit, carry through, return.
func swing_pose() -> Vector2:
	var wide: float = _wide()
	var side: float = _swing_side()
	var back: Vector2 = Vector2(-wide * side, 18.0 if fighter.attack.heavy else 10.0)
	var through: Vector2 = Vector2(wide * side, -22.0 if fighter.attack.heavy else -14.0)
	var rest: Vector2 = Vector2(fighter.loadout.rest_angle, 0.0)
	var hit: float = fighter.attack.windup()
	var swing_start: float = fighter.attack.swing_start()
	var end: float = hit + fighter.loadout.follow_time
	var t: float = fighter.attack.time
	if t < swing_start:
		var from: Vector2 = (
			fighter.attack.swing_from
			if fighter.attack.chained > 0 or fighter.attack.riposte
			else rest
		)
		return from.lerp(back, ease(t / swing_start, fighter.loadout.windup_ease))
	if t < hit:
		var into: float = inverse_lerp(swing_start, hit, t)
		return back.lerp(through, 0.5 * pow(into, fighter.loadout.snap_power))
	var done: float = hit + fighter.attack.active() + fighter.attack.recovery()
	if fighter.bounce > 0.0:
		# Blocked: the blade stops at the guard and springs back the way it came.
		var knocked: Vector2 = Vector2(-fighter.bounce * side, 8.0)
		var sprung: float = fighter.bounce_time + fighter.loadout.follow_time
		if t < sprung:
			var away: float = ease(
				clampf(inverse_lerp(fighter.bounce_time, sprung, t), 0.0, 1.0), 0.3
			)
			return fighter.bounce_contact.lerp(knocked, away)
		return knocked.lerp(rest, smoothstep(sprung, done, t))
	if t < end:
		var out: float = inverse_lerp(hit, end, t)
		return back.lerp(through, 1.0 - 0.5 * pow(1.0 - out, fighter.loadout.follow_power))
	return through.lerp(rest, smoothstep(end, done, t))


## How far to each side the swing is drawn, in degrees.
func _wide() -> float:
	# A wider arc is drawn as a wider swing; 100 degrees is the plain sword's.
	var wide: float = (
		(130.0 if fighter.attack.heavy else 80.0) * fighter.loadout.arc_degrees / 100.0
	)
	return wide if fighter.attack.heavy or fighter.attack.leap else wide * fighter.loadout.cut_sweep


## A light cut runs slanted: high where it is drawn back, level at the hit, low where it ends.
func _slant() -> Vector3:
	if not _attacking() or fighter.attack.heavy or fighter.attack.leap:
		return Vector3.ZERO
	# 1 drawn back, 0 at the hit, -1 followed through.
	var drawn: float = clampf(-swing_pose().x * _swing_side() / _wide(), -1.0, 1.0)
	# Gone again as the sword returns to rest, or a rest held far out would raise the blade.
	if fighter.attack.time > fighter.attack.windup():
		drawn *= 1.0 - _rest_share()
	var raised: float = fighter.loadout.cut_raise if drawn > 0.0 else fighter.loadout.cut_drop
	var hands: Vector2 = fighter.loadout.cut_hands * drawn
	return Vector3(-hands.x * _swing_side(), hands.y, raised * drawn)


## Degrees the sword is raised in a leap: overhead, then straight down into the hit.
func _leap_pitch() -> float:
	var down: float = -25.0
	var hit: float = fighter.attack.windup()
	var swing_start: float = fighter.attack.swing_start()
	if fighter.attack.time < swing_start:
		return LEAP_PITCH * ease(fighter.attack.time / swing_start, fighter.loadout.windup_ease)
	if fighter.bounce > 0.0:
		var away: float = clampf(
			(fighter.attack.time - fighter.bounce_time) / fighter.loadout.follow_time, 0.0, 1.0
		)
		# Springs off the guard, then sinks with the body.
		return lerpf(
			fighter.bounce * ease(away, 0.3),
			down * fighter.attack.crouch(),
			fighter.attack.settled()
		)
	if fighter.attack.time < hit:
		return lerpf(LEAP_PITCH, 0.0, pow(inverse_lerp(swing_start, hit, fighter.attack.time), 2.0))
	return down * fighter.attack.crouch()


## -1 for a forehand, right to left as a right hand cuts, 1 for the cut back.
func _swing_side() -> float:
	return 1.0 if fighter.attack.chained % 2 == 1 else -1.0


## Blade angle relative to the hand: trails into the hit, then flicks past it.
## Zero at the moment of the hit, so contact stays where the hit is judged.
func whip() -> float:
	if fighter.attack.leap:
		return 0.0
	if fighter.bounce > 0.0 and fighter.attack.time >= fighter.bounce_time:
		# The wrist straightens as the blade springs back.
		var straight: float = (
			(fighter.attack.time - fighter.bounce_time) / fighter.loadout.follow_time
		)
		return fighter.bounce_whip * clampf(1.0 - straight, 0.0, 1.0)
	var hit: float = fighter.attack.windup()
	var swing_start: float = fighter.attack.swing_start()
	var end: float = hit + fighter.loadout.follow_time
	if fighter.attack.time <= swing_start or fighter.attack.time >= end:
		return 0.0
	if fighter.attack.time < hit:
		var into: float = inverse_lerp(swing_start, hit, fighter.attack.time)
		return -fighter.loadout.whip_degrees * _swing_side() * sin(PI * into * into)
	return (
		fighter.loadout.whip_degrees
		* _swing_side()
		* 0.6
		* sin(PI * inverse_lerp(hit, end, fighter.attack.time))
	)


## Debug view: attack reach and arc (red while it can hit) and the hurt radius.
func _draw_hitbox() -> void:
	var mesh: ImmediateMesh = _hitbox.mesh as ImmediateMesh
	mesh.clear_surfaces()
	if not fighter.show_hitbox:
		return
	var live: bool = (
		fighter.state == fighter.attack and fighter.attack.phase() == AttackState.Phase.ACTIVE
	)
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	mesh.surface_set_color(Color.RED if live else Color.GRAY)
	mesh.surface_add_vertex(Vector3.ZERO)
	for i: int in 17:
		var a: float = deg_to_rad(fighter.loadout.arc_degrees) * (i / 16.0 - 0.5)
		mesh.surface_add_vertex(Vector3(sin(a), 0.0, -cos(a)) * fighter.loadout.reach)
	mesh.surface_add_vertex(Vector3.ZERO)
	mesh.surface_end()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	mesh.surface_set_color(Color.GREEN)
	for i: int in 25:
		var a: float = TAU * i / 24.0
		mesh.surface_add_vertex(Vector3(sin(a), 0.0, cos(a)) * fighter.RADIUS)
	mesh.surface_end()
