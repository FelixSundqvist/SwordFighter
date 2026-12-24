class_name Tuning
extends Resource
## Values shared by both fighters. Read at use time, so edits apply immediately.

@export_group("Health and stamina")
@export var max_health: float = 150.0
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 38.0
@export var regen_delay: float = 0.5
## How softly the bar slides down when stamina is spent (seconds; about three of these to settle).
@export var stamina_drain_time: float = 0.08
## Recovery starts at this share of stamina_regen and builds to the full share over the ramp time.
## Both shares at 1 give a steady rate.
@export var regen_start_scale: float = 0.5
@export var regen_full_scale: float = 1.5
@export var regen_ramp_time: float = 1.0
## Time you can do nothing after running out of stamina.
@export var exhausted_time: float = 1.0
## Stamina per second lost by moving while blocking.
@export var block_stamina_drain: float = 3.0

@export_group("Parry, riposte and stagger")
@export var parry_rearm: float = 0.35
## How long after a parry a light press becomes a riposte.
@export var riposte_window: float = 1.0
## Being parried locks you this long. Only a dodge gets out early.
@export var parried_stagger: float = 0.45
## How long after being parried that dodge opens.
@export var parried_dodge_delay: float = 0.28
## Shorter than a normal dodge, so a late counter can still catch you.
@export var parried_dodge_distance: float = 0.6
## More than a normal dodge: the one who parried keeps an edge even if you escape.
@export var parried_dodge_cost: float = 35.0
@export var guard_break_stagger: float = 1.2
## Ends just before a chained cut lands, so blocking or dodging it takes quick hands.
@export var hit_stagger: float = 0.34
## A blow on someone recovering from a swing or exhausted does this much more.
@export var punish_damage_scale: float = 1.4
## Width of the front arc a block covers.
@export var block_arc_degrees: float = 180.0

@export_group("Impact and feel")
## Colours of the contact effects, one per outcome so they can be told apart.
@export var hit_color: Color = Color(1.0, 0.38, 0.06)
@export var counter_color: Color = Color(1.0, 0.8, 0.2)
@export var block_color: Color = Color(1.0, 0.65, 0.25)
@export var parry_color: Color = Color(1.0, 0.97, 0.88)
## The colour family of the open states a release ends.
@export var release_color: Color = Color(0.85, 0.45, 1.0)
## A heavy strike reaching full charge.
@export var charge_color: Color = Color(0.25, 0.45, 1.0)
## Both fighters freeze this long when a blow lands, is blocked or is parried.
@export var hit_stop: float = 0.03
## A heavy strike or guard break freezes longer and shakes the camera (strength in metres).
@export var heavy_hit_stop: float = 0.08
## A hit that takes someone out of a long stagger or exhaustion knocks them this far (metres).
@export var knockback_distance: float = 2.2
## A block of a light blow: felt, but less than a parry.
@export var block_hit_stop: float = 0.08
@export var block_shake: float = 0.06
@export var block_recoil: float = 18.0
## Size of the flash and sparks of a block, as a share of a parry's.
@export var block_spark_scale: float = 0.55
## A blow that punishes someone recovering or exhausted.
@export var punish_hit_stop: float = 0.11
## A riposte that lands is felt more than any other blow.
@export var riposte_hit_stop: float = 0.14
## A parry stands out from a block, and the blow that ends a round from everything else.
@export var parry_hit_stop: float = 0.12
@export var final_hit_stop: float = 0.3
## Degrees a struck fighter is knocked off balance, and seconds to recover. Only drawn.
@export var recoil: float = 14.0
@export var recoil_time: float = 0.25
## The same for a heavy strike, counter, guard break or final blow.
@export var heavy_recoil: float = 28.0
@export var heavy_recoil_time: float = 0.5
## Being parried throws the attacker off furthest, with a flash and sparks where the blades meet.
@export var parry_recoil: float = 40.0
@export var parry_shake: float = 0.08
@export var flash_size: float = 0.7
@export var flash_time: float = 0.12
@export var spark_speed: float = 7.0
@export var spark_time: float = 0.4
## Hit flash size as a share of a parry's. Counter, full charge and final blow are 1.
@export var light_hit_scale: float = 0.7
@export var heavy_hit_scale: float = 0.85
## The final blow's flash lingers.
@export var final_flash_time: float = 0.35
## Dust off the floor: full size on a leap landing and the loser's fall, a share of it
## on a jump landing or heavy step.
@export var dust_color: Color = Color(0.78, 0.72, 0.62)
@export var dust_size: float = 0.18
@export var dust_speed: float = 4.0
@export var dust_time: float = 0.45
@export var small_dust_scale: float = 0.55
## The loser of a round is thrown this far and high (metres), landing after this many seconds.
@export var thrown_distance: float = 3.0
@export var thrown_height: float = 0.7
@export var thrown_time: float = 0.55
@export var heavy_shake: float = 0.12
@export var riposte_shake: float = 0.18
@export var shake_time: float = 0.25
## The swoosh starts this long before the hit, or with the swing if the wind-up is shorter.
@export var swoosh_lead: float = 0.12
## Degrees the attacker's blade is knocked back by a block, and by a parry.
@export var block_bounce: float = 55.0
@export var parry_bounce: float = 125.0

@export_group("Movement")
## Share of walking speed when backing straight away from the opponent.
@export var retreat_scale: float = 0.65

@export_group("Dodge")
@export var dodge_cost: float = 25.0
@export var dodge_time: float = 0.35
@export var dodge_iframes: float = 0.22
@export var dodge_distance: float = 2.5
## Above 1 gives the dodge a short build-up.
@export var dodge_buildup: float = 1.5
## Above 1 makes the dodge burst and then settle.
@export var dodge_snap: float = 3.0
@export var dodge_cooldown: float = 0.8
## A light press this soon after a dodge ends is still the quick cut out of it.
@export var dodge_attack_window: float = 0.2

@export_group("Jump")
@export var jump_cost: float = 15.0
@export var jump_time: float = 0.5
## Stuck on the ground this long after a jump without an attack.
@export var jump_landing: float = 0.5
## How long into a jump the leaping attack can still start.
@export var jump_attack_window: float = 0.35
## Jump this soon after an attack press turns the swing into a leap.
@export var leap_press_gap: float = 0.1
## Only drawn: a jump does not carry you over a swing.
@export var jump_height: float = 0.7

@export_group("Controls and rounds")
@export var input_buffer: float = 0.15
@export var turn_speed: float = 10.0
@export var round_pause: float = 2.0

@export_group("Camera")
@export var camera_distance: float = 4.0
@export var camera_height: float = 2.6
@export var camera_shoulder: float = 1.5

@export_group("Opponent")
## In the practice modes, how long it stands before it is exhausted or broken again.
@export var ai_practice_gap: float = 1.5
## The avoidant opponent turns along the wall this far from the middle of the arena (metres).
@export var ai_flee_wall: float = 7.0
@export var ai_reaction: float = 0.22
@export var ai_defend_chance: float = 0.6
## Share of the opponent's blocks that are timed as parries.
@export var ai_parry_chance: float = 0.25
## When the opponent presses a parry: this share of the parry window before the hit.
@export var ai_parry_timing: float = 0.5
@export var ai_attack_rate: float = 1.3
## Seconds the opponent holds back at round start and after it swings or is staggered.
@export var ai_wait: float = 0.6
@export var ai_heavy_share: float = 0.3
## Share of the opponent's heavy swings it holds back, for up to the longest charge.
@export var ai_charge_share: float = 0.5
## Share of the opponent's landed light swings it follows with a second.
@export var ai_chain_share: float = 0.35
## Share of the opponent's parries it answers with a riposte.
@export var ai_riposte_share: float = 0.6
## Share of those ripostes held back by the delay, to catch an early dodge.
@export var ai_riposte_delay_share: float = 0.5
@export var ai_riposte_delay: float = 0.2
## How long the opponent presses on after you dodge out of its parry.
@export var ai_chase_time: float = 1.0
## Share of your parries the opponent tries to dodge out of, up to the spread after it opens.
@export var ai_escape_share: float = 0.6
@export var ai_escape_spread: float = 0.12
## Share of the opponent's defences that are dodges.
@export var ai_dodge_share: float = 0.25
