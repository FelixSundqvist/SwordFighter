class_name Fighter
extends CharacterBody3D
## One duellist. Player and AI both drive it through move_dir, block_held, heavy_held and press().

const RADIUS: float = 0.4
## Presses that combine: a jump with any of the others is one leap.
const LEAP_PRESSES: Array[StringName] = [&"jump", &"light", &"heavy", &"leap"]
const RIPOSTE_GLOW: Material = preload("res://fighter/riposte_glow.tres")

@export var tuning: Tuning
@export var loadout: Loadout
@export var color: Color = Color.WHITE

var opponent: Fighter
var move_dir: Vector3 = Vector3.ZERO
var block_held: bool = false
## Keeps a heavy strike charging.
var heavy_held: bool = false
var locked_on: bool = true
var buffered: StringName = &""
var health: float = 0.0
## Practice: blows stop at the last point of health.
var immortal: bool = false
var stamina: float = 0.0
var clock: float = 0.0
var dodge_ready_at: float = 0.0
## Until then a light press is the quick cut out of a dodge.
var quick_until: float = -1.0
## Time left to turn a parry into a riposte.
var riposte_left: float = 0.0
## Seconds the body still shows white from a blow. Only drawn.
var flash_left: float = 0.0
## Seconds of exhaustion still to serve. A clean hit ends it.
var exhaustion: float = 0.0
var block_released_at: float = -100.0
var show_hitbox: bool = false
## Where the state word floats. Low for the player, whose head is in front of the opponent.
var label_height: float = 2.3
## How far this blade was knocked back off the other fighter's guard, in degrees.
var bounce: float = 0.0
## Where and when a blocked blade met the guard.
var bounce_contact: Vector2 = Vector2.ZERO
var bounce_time: float = 0.0
var bounce_whip: float = 0.0
var recoil: Recoil = Recoil.new()

var idle: IdleState = IdleState.new()
var block: BlockState = BlockState.new()
var attack: AttackState = AttackState.new()
var dodge: DodgeState = DodgeState.new()
var stagger: StaggerState = StaggerState.new()
var jump: JumpState = JumpState.new()
var dead: DeadState = DeadState.new()
var exhausted: ExhaustedState = ExhaustedState.new()
var state: FighterState = idle

## How far up its curve recovery is, as a share of stamina_regen.
var regen_scale: float:
	get:
		var ramp: float = clampf(_recovering_for / maxf(0.01, tuning.regen_ramp_time), 0.0, 1.0)
		return lerpf(tuning.regen_start_scale, tuning.regen_full_scale, ramp)

var _buffer_left: float = 0.0
var _regen_wait: float = 0.0
## Seconds spent recovering since stamina was last spent. Guarding pauses it.
var _recovering_for: float = 0.0
var _word: Label3D
var _event: Label3D
var _event_left: float = 0.0
var _lift: float = 0.0
var _sunk: float = 0.0
var _tilt: float = 0.0
var _kick: float = 0.0
## How far the sword has moved into the guard across the body, 0 to 1.
var _guard: float = 0.0
## Sword yaw and pitch of the current pose, before it sags.
var _aim: Vector2 = Vector2.ZERO
## Added to the aim while open, as (yaw, pitch): blended on its own, so a cut never pops out of it.
var _sag: Vector2 = Vector2.ZERO
var _material: StandardMaterial3D = StandardMaterial3D.new()
var _charge_glow: StandardMaterial3D = StandardMaterial3D.new()
var _charge_light: OmniLight3D = OmniLight3D.new()

@onready var _body: MeshInstance3D = $Body
@onready var _sword: Node3D = $SwordPivot
@onready var _sword_height: float = _sword.position.y
@onready var _wrist: Node3D = $SwordPivot/Wrist
@onready var _blade: MeshInstance3D = $SwordPivot/Wrist/Blade
@onready var _shield: MeshInstance3D = $Shield
@onready var _hitbox: MeshInstance3D = $Hitbox


func _ready() -> void:
	for s: FighterState in [idle, block, attack, dodge, jump, stagger, dead, exhausted]:
		s.fighter = self
	_body.material_override = _material
	_charge_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_charge_light.omni_range = 4.0
	_charge_light.position.z = -0.8
	_charge_light.visible = false
	_wrist.add_child(_charge_light)
	_word = _floating_label(64)
	_event = _floating_label(80)
	health = tuning.max_health
	stamina = tuning.max_stamina


func reset(spawn: Vector3) -> void:
	exhaustion = 0.0
	riposte_left = 0.0
	recoil.degrees = 0.0
	change(idle)
	position = spawn
	health = tuning.max_health
	stamina = tuning.max_stamina
	buffered = &""
	block_held = false
	heavy_held = false
	move_dir = Vector3.ZERO
	velocity = Vector3.ZERO
	clock = 0.0
	dodge_ready_at = 0.0
	_recovering_for = 0.0
	quick_until = -1.0
	block_released_at = -100.0
	if opponent != null:
		rotation.y = _yaw_to(Vector3(-spawn.x, 0.0, -spawn.z))


func press(action: StringName) -> void:
	# In either order, and further presses do not undo it.
	var both: bool = buffered in LEAP_PRESSES and action in LEAP_PRESSES and buffered != action
	if both and (buffered in [&"jump", &"leap"] or action == &"jump"):
		action = &"leap"
	buffered = action
	_buffer_left = tuning.input_buffer


func consume() -> void:
	buffered = &""


func change(next: FighterState) -> void:
	# The action that used the last stamina finishes first.
	if exhaustion > 0.0 and (next == idle or next == block):
		next = exhausted
	# A parry sets it again after its stagger starts.
	bounce = 0.0
	state.exit()
	state = next
	state.enter()
	print("[%.2f] %s -> %s" % [clock, name, state_name()])


func state_name() -> String:
	return (state.get_script() as Script).get_global_name().trim_suffix("State").to_lower()


func tick(delta: float) -> void:
	clock += delta
	_buffer_left -= delta
	riposte_left = maxf(0.0, riposte_left - delta)
	if _buffer_left <= 0.0:
		consume()
	state.tick(delta)
	_regen(delta)
	move_and_slide()


func _regen(delta: float) -> void:
	_regen_wait -= delta
	# Staggered counts too, or a guard break leaves nothing to block with.
	if _regen_wait > 0.0 or (state != idle and state != exhausted and state != stagger):
		return
	_recovering_for += delta
	var rate: float = tuning.stamina_regen * regen_scale
	stamina = minf(tuning.max_stamina, stamina + rate * delta)


func spend(amount: float) -> void:
	if stamina > 0.0 and stamina <= amount:
		exhaustion = tuning.exhausted_time
		# Too tired to counter, so stop offering it.
		riposte_left = 0.0
	stamina = maxf(0.0, stamina - amount)
	_regen_wait = tuning.regen_delay
	_recovering_for = 0.0


func try_attack() -> bool:
	if (buffered != &"light" and buffered != &"heavy") or stamina <= 0.0:
		return false
	attack.heavy = buffered == &"heavy"
	consume()
	change(attack)
	if riposte_left > 0.0 and not attack.heavy:
		attack.riposte = true
		var waited: float = tuning.riposte_window - riposte_left
		attack.held = waited >= loadout.riposte_held_after
		# Cuts from wherever the blade is now: still in the guard, or on its way down.
		attack.swing_from = Vector2(-_sword.rotation_degrees.y, _body.rotation_degrees.x)
	elif not attack.heavy:
		attack.from_dodge = clock <= quick_until
	quick_until = -1.0
	riposte_left = 0.0
	return true


func can_dodge() -> bool:
	# Stamina can return before the exhaustion is served.
	return stamina > 0.0 and exhaustion <= 0.0 and clock >= dodge_ready_at


## `escaping` is the dodge out of a parry: the same move, at a dearer price.
func try_dodge(escaping: bool = false) -> bool:
	if buffered != &"dodge" or not can_dodge():
		return false
	consume()
	spend(loadout.parried_dodge_cost if escaping else loadout.dodge_cost)
	change(dodge)
	if not escaping:
		quick_until = clock + loadout.dodge_time + loadout.dodge_attack_window
	return true


func try_jump() -> bool:
	if (buffered != &"jump" and buffered != &"leap") or stamina <= 0.0:
		return false
	var leaping: bool = buffered == &"leap"
	consume()
	spend(loadout.jump_cost)
	# An attack in the air is a leap, so stop offering the counter.
	riposte_left = 0.0
	change(jump)
	if leaping:
		_leap()
	return true


## The attack out of a jump.
func try_leap() -> bool:
	if buffered not in LEAP_PRESSES or buffered == &"jump":
		return false
	# Pressed right after the jump is one move, even if the jump took the last stamina.
	if stamina <= 0.0 and jump.time > tuning.leap_press_gap:
		return false
	_leap()
	return true


func _leap() -> void:
	consume()
	riposte_left = 0.0
	attack.heavy = false
	attack.leap_from = jump.height()
	change(attack)
	attack.leap = true


## Committed or helpless: a leaping attack does its full damage.
func is_open() -> bool:
	return state in [attack, jump, stagger, exhausted]


func turn(delta: float) -> void:
	var dir: Vector3 = move_dir
	if locked_on and opponent != null:
		dir = opponent.position - position
	if Vector2(dir.x, dir.z).length() > 0.1:
		rotation.y = lerp_angle(rotation.y, _yaw_to(dir), minf(1.0, tuning.turn_speed * delta))


func _yaw_to(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func _within(other: Fighter, arc_degrees: float) -> bool:
	var to: Vector3 = other.position - position
	to.y = 0.0
	return (-basis.z).angle_to(to) <= deg_to_rad(arc_degrees / 2.0)


## True while a swing that has not landed yet can reach the opponent.
# shortcut: range-and-arc test, not blade collision; change if weapons need precise contact.
func can_hit(other: Fighter) -> bool:
	if state != attack or attack.has_hit or attack.phase() != AttackState.Phase.ACTIVE:
		return false
	var flat: Vector2 = Vector2(other.position.x - position.x, other.position.z - position.z)
	return flat.length() <= loadout.reach + RADIUS and _within(other, loadout.arc_degrees)


func receive_hit(attacker: Fighter, heavy: bool) -> StringName:
	if state == dead:
		return &"ignored"
	if state == dodge and dodge.invulnerable():
		return &"dodged"
	var weapon: Loadout = attacker.loadout
	var damage: float = weapon.heavy_damage if heavy else weapon.light_damage
	if attacker.attack.leap:
		damage = weapon.leap_damage
	damage *= attacker.attack.damage_scale()
	var result: StringName = &"hit"
	if state == block and _within(attacker, tuning.block_arc_degrees):
		if block.parry_open() and not attacker.attack.riposte:
			attacker.stun(tuning.parried_stagger)
			attacker.stagger.escapable = true
			attacker.bounce = tuning.parry_bounce
			attacker.dodge_ready_at = maxf(
				attacker.dodge_ready_at, attacker.clock + attacker.loadout.parried_dodge_delay
			)
			riposte_left = tuning.riposte_window
			return &"parried"
		var held: float = lerpf(1.0, weapon.charge_drain_scale, attacker.attack.power())
		var drain: float = weapon.heavy_block_drain * held if heavy else weapon.light_block_drain
		# A full charge takes everything, which is what breaks the guard.
		if attacker.attack.power() >= 1.0:
			drain = stamina
		spend(drain)
		# Chip damage never kills: only a clean hit can.
		health = maxf(minf(health, 1.0), health - damage * loadout.chip_fraction)
		attacker.attack.extra_recovery += weapon.blocked_recovery
		attacker.bounce_off(tuning.block_bounce)
		result = &"blocked"
		if stamina <= 0.0:
			# The guard break is the punishment; no exhaustion on top.
			exhaustion = 0.0
			stun(tuning.guard_break_stagger)
			result = &"guard_break"
		else:
			var cost: float = weapon.heavy_cost if heavy else weapon.light_cost
			if attacker.attack.leap:
				cost = weapon.leap_cost
			attacker.spend(cost * weapon.blocked_extra_cost)
	else:
		attacker.attack.opened = attacker.attack.leap and is_open()
		if attacker.attack.opened:
			damage = weapon.leap_open_damage
		var recovering: bool = state == attack and attack.phase() == AttackState.Phase.RECOVERY
		if not attacker.attack.opened and (recovering or exhaustion > 0.0):
			attacker.attack.punished = true
			damage *= tuning.punish_damage_scale
		health -= damage
		var released: bool = exhaustion > 0.0 or (state == stagger and stagger.long)
		attacker.attack.released = released
		if exhaustion > 0.0:
			# One punish only. Stamina starts back at once, or there is nothing to defend with.
			exhaustion = 0.0
			_regen_wait = 0.0
			# Mid-curve, so there is enough to defend with.
			_recovering_for = tuning.regen_ramp_time * 0.5
		stun(tuning.hit_stagger)
		if released:
			var away: Vector3 = position - attacker.position
			away.y = 0.0
			stagger.push = away.normalized() * tuning.knockback_distance
	# Only a swing that got through can flow into a second.
	attacker.attack.landed = result != &"blocked"
	if health <= 0.0 and immortal:
		health = 1.0
	if health <= 0.0:
		health = 0.0
		change(dead)
	return result


func stun(seconds: float) -> void:
	riposte_left = 0.0
	quick_until = -1.0
	stagger.left = seconds
	stagger.escapable = false
	stagger.long = seconds > tuning.hit_stagger
	stagger.push = Vector3.ZERO
	change(stagger)


## Springs a swing back from wherever the blade is now.
func bounce_off(degrees: float) -> void:
	bounce = 0.0
	bounce_contact = _swing_pose()
	bounce_whip = _whip()
	bounce_time = attack.time
	bounce = degrees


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
	var word: String = StateLook.word(self)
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
	_draw_labels(delta)
	_draw_hitbox()


func _pose(delta: float) -> void:
	# The swing is followed exactly; changes between states are blended so nothing pops.
	var blend: float = 1.0 if state == attack else 1.0 - exp(-25.0 * delta)
	var height: float = jump.height() if state == jump else 0.0
	if state == attack:
		height = attack.height()
	var fallen: float = 0.0
	if state == dead:
		fallen = dead.fallen()
		height = dead.height()
	_lift = lerpf(_lift, height, 1.0 if state == jump else blend)
	var angle: float = -30.0
	var lean: float = 0.0
	var squash: float = 1.0
	if state == attack:
		var pose: Vector2 = _swing_pose()
		if attack.leap:
			var dive: float = -20.0 * clampf(attack.time / attack.windup(), 0.0, 1.0)
			pose = Vector2(0.0, dive * (1.0 - attack.settled()))
			squash = 1.0 - 0.4 * attack.crouch()
		angle = pose.x
		lean = pose.y
		var drawn: float = _charge_shown()
		if drawn > 0.0:
			# Drawn further back the longer it is held, trembling once full.
			var shiver: float = 3.0 * sin(clock * 70.0 + attack.charge * 70.0)
			angle -= 35.0 * drawn - (shiver if attack.power() >= 1.0 else 0.0)
			lean += 8.0 * drawn
	elif state == exhausted:
		# Bent over and heaving until the breath is back.
		lean = -tuning.exhausted_lean
		var breath: float = 0.5 - 0.5 * cos(TAU * tuning.exhausted_breath_rate * exhausted.time)
		squash = 1.0 - tuning.exhausted_breath * breath
	elif state == stagger and bounce > 0.0:
		# Parried: the sword stays knocked away.
		angle = -bounce
	elif state == dodge:
		squash = 1.0 - 0.25 * sin(dodge.travelled() * PI)
	# Gold from the moment a riposte is ready until the counter is over.
	var gold: bool = riposte_left > 0.0 or (state == attack and attack.riposte)
	_blade.material_override = RIPOSTE_GLOW if gold else null
	# A thicker blade reads from behind, where the colour alone was missed.
	var thick: float = loadout.blade_thickness * (2.5 if gold else 1.0)
	# The tip ends at the reach, so a blow that lands is seen to touch.
	var mesh: BoxMesh = _blade.mesh as BoxMesh
	var length: float = loadout.reach + _wrist.position.z
	_blade.scale = Vector3(thick, thick, length / mesh.size.z)
	_blade.position.z = -length / 2.0
	_pose_charge(thick)
	# Nearly the full colour: the word above says who does what.
	_material.albedo_color = color.lerp(StateLook.COLORS.get(StateLook.word(self), color), 0.85)
	flash_left = maxf(0.0, flash_left - delta)
	_material.emission_enabled = flash_left > 0.0
	_material.emission = Color.WHITE
	_shield.visible = loadout.has_shield
	# Negative yaw is the right-hand side when facing -Z.
	# Without a shield the blade is the guard: hands low on the right, blade up across the body.
	var crossed: bool = state == block and not loadout.has_shield
	_guard = lerpf(_guard, 1.0 if crossed else 0.0, 1.0 - exp(-25.0 * delta))
	var yaw: float = 90.0 if crossed else -angle
	_aim.x = lerpf(_aim.x, yaw, blend)
	var raised: float = _leap_pitch() if state == attack and attack.leap else 0.0
	if crossed:
		raised = 30.0
	_aim.y = lerpf(_aim.y, raised, blend)
	_sag = _sag.lerp(_open_sag(), 1.0 - exp(-25.0 * delta))
	_sword.rotation_degrees.y = _aim.x + _sag.x
	_sword.rotation_degrees.x = _aim.y + _sag.y
	_sunk = lerpf(_sunk, attack.crouch() if state == attack else 0.0, blend)
	_sword.position.x = 0.75 * _guard
	_sword.position.y = _sword_height + _lift - 0.5 * _sunk - 0.35 * _guard
	# The sword lands with the body.
	_sword.position.y = lerpf(_sword.position.y, 0.1 + _lift, fallen)
	# Falls the way it was knocked.
	var down: float = -90.0 if recoil.degrees < 0.0 else 90.0
	_tilt = lerpf(_tilt, lerpf(lean, down, fallen), blend)
	_kick = lerpf(_kick, recoil.left(clock), 1.0 - exp(-50.0 * delta))
	# Tips over the feet, taking the sword and shield along.
	var tip: float = sin(deg_to_rad(_kick))
	_sword.position.z = _sword_height * tip - 0.55 * _guard
	_wrist.rotation_degrees.y = -_whip() if state == attack else 0.0
	_body.rotation_degrees.x = _tilt + _kick
	_body.scale.y = lerpf(_body.scale.y, squash, blend)
	_body.position.y = lerpf(0.9 * _body.scale.y, 0.4, fallen) + _lift
	_body.position.z = 0.9 * tip
	_pose_shield(fallen, tip)


## How much of the charge is on show: all of it while held, gone by the time it lands.
func _charge_shown() -> float:
	if state != attack or attack.charge <= 0.0:
		return 0.0
	var to_go: float = (attack.windup() - attack.time) / maxf(0.01, loadout.swing_time)
	return attack.power() * clampf(to_go, 0.0, 1.0)


## The blade glows from light to deep blue and swells; once full it flickers white.
func _pose_charge(thick: float) -> void:
	var shown: float = _charge_shown()
	_charge_light.visible = shown > 0.0
	if shown <= 0.0:
		return
	var tint: Color = tuning.charge_glow_from.lerp(tuning.charge_glow_to, shown)
	# Counted in charge, not clock time, so it flickers at the same rate at any speed.
	if attack.power() >= 1.0 and fmod(attack.charge, 0.16) < 0.08:
		tint = Color.WHITE
	_charge_glow.albedo_color = tint
	_charge_light.light_color = tint
	_charge_light.light_energy = 3.0 * shown
	_blade.material_override = _charge_glow
	_blade.scale.x = thick + 1.5 * shown
	_blade.scale.y = _blade.scale.x


## Held at the left side, brought to the front while blocking. Sinks and falls with the body.
func _pose_shield(fallen: float, tip: float) -> void:
	var held: Vector3 = Vector3(0.0, 1.15, -0.6) if state == block else Vector3(-0.5, 1.0, -0.2)
	var height: float = held.y * _body.scale.y - 0.5 * _sunk + _lift
	_shield.position = Vector3(held.x, lerpf(height, 0.05 + _lift, fallen), held.z + height * tip)
	_shield.rotation_degrees.x = -90.0 * fallen


## How far the sword drops from its aim when its owner cannot use it.
func _open_sag() -> Vector2:
	if state == exhausted:
		# The tip rests on the ground.
		return Vector2(-45.0, -37.0)
	if state == dodge:
		return Vector2(-100.0, -25.0)
	# A parried blade is already knocked away.
	if state == stagger and bounce == 0.0:
		return Vector2(-80.0, -35.0)
	return Vector2.ZERO


## Where the blade is mid-swing: angle including the wrist, and body lean.
func blade_pose() -> Vector2:
	return _swing_pose() + Vector2(_whip(), 0.0)


## Sword angle (x) and body lean (y): pull back, snap into the hit, carry through, return.
func _swing_pose() -> Vector2:
	# A wider arc is drawn as a wider swing; 100 degrees is the plain sword's.
	var wide: float = (130.0 if attack.heavy else 80.0) * loadout.arc_degrees / 100.0
	var side: float = _swing_side()
	var back: Vector2 = Vector2(-wide * side, 18.0 if attack.heavy else 10.0)
	var through: Vector2 = Vector2(wide * side, -22.0 if attack.heavy else -14.0)
	var rest: Vector2 = Vector2(-30.0, 0.0)
	var hit: float = attack.windup()
	var swing_start: float = maxf(0.01, hit - loadout.swing_time)
	var end: float = hit + loadout.follow_time
	var t: float = attack.time
	if t < swing_start:
		var from: Vector2 = attack.swing_from if attack.chained > 0 or attack.riposte else rest
		return from.lerp(back, ease(t / swing_start, loadout.windup_ease))
	if t < hit:
		var into: float = inverse_lerp(swing_start, hit, t)
		return back.lerp(through, 0.5 * pow(into, loadout.snap_power))
	var done: float = hit + attack.active() + attack.recovery()
	if bounce > 0.0:
		# Blocked: the blade stops at the guard and springs back the way it came.
		var knocked: Vector2 = Vector2(-bounce * side, 8.0)
		var sprung: float = bounce_time + loadout.follow_time
		if t < sprung:
			var away: float = ease(clampf(inverse_lerp(bounce_time, sprung, t), 0.0, 1.0), 0.3)
			return bounce_contact.lerp(knocked, away)
		return knocked.lerp(rest, smoothstep(sprung, done, t))
	if t < end:
		var out: float = inverse_lerp(hit, end, t)
		return back.lerp(through, 1.0 - 0.5 * pow(1.0 - out, loadout.follow_power))
	return through.lerp(rest, smoothstep(end, done, t))


## Degrees the sword is raised in a leap: overhead, then straight down into the hit.
func _leap_pitch() -> float:
	var up: float = 110.0
	var down: float = -25.0
	var hit: float = attack.windup()
	var swing_start: float = maxf(0.01, hit - loadout.swing_time)
	if attack.time < swing_start:
		return up * ease(attack.time / swing_start, loadout.windup_ease)
	if bounce > 0.0:
		var away: float = clampf((attack.time - bounce_time) / loadout.follow_time, 0.0, 1.0)
		# Springs off the guard, then sinks with the body.
		return lerpf(bounce * ease(away, 0.3), down * attack.crouch(), attack.settled())
	if attack.time < hit:
		return lerpf(up, 0.0, pow(inverse_lerp(swing_start, hit, attack.time), 2.0))
	return down * attack.crouch()


## 1 for a forehand cut, -1 for a cut back.
func _swing_side() -> float:
	return -1.0 if attack.chained % 2 == 1 else 1.0


## Blade angle relative to the hand: trails into the hit, then flicks past it.
## Zero at the moment of the hit, so contact stays where the hit is judged.
func _whip() -> float:
	if attack.leap:
		return 0.0
	if bounce > 0.0 and attack.time >= bounce_time:
		# The wrist straightens as the blade springs back.
		var straight: float = (attack.time - bounce_time) / loadout.follow_time
		return bounce_whip * clampf(1.0 - straight, 0.0, 1.0)
	var hit: float = attack.windup()
	var swing_start: float = maxf(0.01, hit - loadout.swing_time)
	var end: float = hit + loadout.follow_time
	if attack.time <= swing_start or attack.time >= end:
		return 0.0
	if attack.time < hit:
		var into: float = inverse_lerp(swing_start, hit, attack.time)
		return -loadout.whip_degrees * _swing_side() * sin(PI * into * into)
	return (
		loadout.whip_degrees * _swing_side() * 0.6 * sin(PI * inverse_lerp(hit, end, attack.time))
	)


## Debug view: attack reach and arc (red while it can hit) and the hurt radius.
func _draw_hitbox() -> void:
	var mesh: ImmediateMesh = _hitbox.mesh as ImmediateMesh
	mesh.clear_surfaces()
	if not show_hitbox:
		return
	var live: bool = state == attack and attack.phase() == AttackState.Phase.ACTIVE
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	mesh.surface_set_color(Color.RED if live else Color.GRAY)
	mesh.surface_add_vertex(Vector3.ZERO)
	for i: int in 17:
		var a: float = deg_to_rad(loadout.arc_degrees) * (i / 16.0 - 0.5)
		mesh.surface_add_vertex(Vector3(sin(a), 0.0, -cos(a)) * loadout.reach)
	mesh.surface_add_vertex(Vector3.ZERO)
	mesh.surface_end()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	mesh.surface_set_color(Color.GREEN)
	for i: int in 25:
		var a: float = TAU * i / 24.0
		mesh.surface_add_vertex(Vector3(sin(a), 0.0, cos(a)) * RADIUS)
	mesh.surface_end()
