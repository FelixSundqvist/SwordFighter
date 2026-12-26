class_name Fighter
extends CharacterBody3D
## One duellist. Player and AI both drive it through move_dir, block_held, heavy_held and press().

const RADIUS: float = 0.4
## Presses that combine: a jump with any of the others is one leap.
const LEAP_PRESSES: Array[StringName] = [&"jump", &"light", &"heavy", &"leap"]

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
## Ground still to be shoved across, and the time left to do it in.
var _shove: Vector3 = Vector3.ZERO
var _shove_left: float = 0.0
## Seconds spent recovering since stamina was last spent. Guarding pauses it.
var _recovering_for: float = 0.0

@onready var view: FighterView = $View


func _ready() -> void:
	for s: FighterState in [idle, block, attack, dodge, jump, stagger, dead, exhausted]:
		s.fighter = self
	health = loadout.max_health
	stamina = loadout.max_stamina


func reset(spawn: Vector3) -> void:
	exhaustion = 0.0
	riposte_left = 0.0
	recoil.degrees = 0.0
	_shove = Vector3.ZERO
	change(idle)
	position = spawn
	health = loadout.max_health
	stamina = loadout.max_stamina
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
	_be_shoved(delta)
	_regen(delta)
	move_and_slide()


## On top of whatever the state does, so a blocker slides with the guard up.
func _be_shoved(delta: float) -> void:
	if _shove.is_zero_approx():
		return
	var share: float = minf(1.0, 2.0 * delta / maxf(delta, _shove_left))
	_shove_left -= delta
	velocity += _shove * share / delta
	_shove -= _shove * share


func _regen(delta: float) -> void:
	_regen_wait -= delta
	# Staggered counts too, or a guard break leaves nothing to block with.
	if _regen_wait > 0.0 or (state != idle and state != exhausted and state != stagger):
		return
	_recovering_for += delta
	var rate: float = loadout.stamina_regen * regen_scale
	stamina = minf(loadout.max_stamina, stamina + rate * delta)


func spend(amount: float) -> void:
	if stamina > 0.0 and stamina <= amount:
		exhaustion = tuning.exhausted_time
		# Too tired to counter, so stop offering it.
		riposte_left = 0.0
	stamina = maxf(0.0, stamina - amount)
	_regen_wait = loadout.regen_delay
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
		attack.swing_from = view.aim()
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
		# Only once bent over: not while the move that took the last stamina is still going.
		var spent: bool = state == exhausted
		if not attacker.attack.opened and (recovering or spent):
			attacker.attack.punished = true
			damage *= tuning.punish_damage_scale
		elif not attacker.attack.opened and not _within(attacker, tuning.block_arc_degrees):
			attacker.attack.from_behind = true
			damage *= tuning.back_damage_scale
		health -= damage
		var released: bool = spent or (state == stagger and stagger.long)
		attacker.attack.released = released
		if released and exhaustion > 0.0:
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
	elif not attacker.attack.released:
		# A release has its own, longer knockback.
		var apart: Vector3 = (position - attacker.position) * Vector3(1.0, 0.0, 1.0)
		_shove = apart.normalized() * weapon.shove_distance
		_shove_left = tuning.shove_time
	return result


func stun(seconds: float) -> void:
	riposte_left = 0.0
	quick_until = -1.0
	stagger.left = seconds
	stagger.escapable = false
	stagger.long = seconds > tuning.hit_stagger
	stagger.push = Vector3.ZERO
	change(stagger)


## Shows what just happened to this fighter, briefly.
func show_event(text: String, tint: Color) -> void:
	view.show_event(text, tint)


## Springs a swing back from wherever the blade is now.
func bounce_off(degrees: float) -> void:
	bounce = 0.0
	bounce_contact = view.swing_pose()
	bounce_whip = view.whip()
	bounce_time = attack.time
	bounce = degrees
