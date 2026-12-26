class_name Tuning
extends Resource
## Values shared by both fighters. Read at use time, so edits apply immediately.

@export_group("Health and stamina")
## How softly the bar slides down when stamina is spent (seconds; about three of these to settle).
@export var stamina_drain_time: float = 0.08
## Recovery starts at this share of stamina_regen and builds to the full share over the ramp time.
## Both shares at 1 give a steady rate.
@export var regen_start_scale: float = 0.5
## Share of stamina_regen reached once the ramp is over.
@export var regen_full_scale: float = 1.5
## Seconds for recovery to build from the start share to the full share.
@export var regen_ramp_time: float = 1.0
## Time you can do nothing after running out of stamina.
@export var exhausted_time: float = 1.0
## Stamina per second lost by moving while blocking.
@export var block_stamina_drain: float = 3.0

@export_group("Parry, riposte and stagger")
## Seconds block must have been released before a new press can parry.
@export var parry_rearm: float = 0.35
## How long after a parry a light press becomes a riposte.
@export var riposte_window: float = 1.0
## Being parried locks you this long. Only a dodge gets out early.
@export var parried_stagger: float = 0.45
## Seconds you are helpless after your guard is broken.
@export var guard_break_stagger: float = 1.2
## Ends just before a chained cut lands, so blocking or dodging it takes quick hands.
@export var hit_stagger: float = 0.34
## Seconds a shove takes to carry the other back, fastest at first.
@export var shove_time: float = 0.2
## A blow on someone recovering from a swing or exhausted does this much more.
@export var punish_damage_scale: float = 1.4
## A blow in the back half does this much more. Not added to a punish or an open leap.
@export var back_damage_scale: float = 1.4
## Width of the front arc a block covers.
@export var block_arc_degrees: float = 180.0

@export_group("Impact and feel")
## Colour of the flash and sparks when a hit lands.
@export var hit_color: Color = Color(1.0, 0.38, 0.06)
## Colour of the flash and sparks when a counter lands.
@export var counter_color: Color = Color(1.0, 0.8, 0.2)
## Colour of the flash and sparks of a block or guard break.
@export var block_color: Color = Color(1.0, 0.65, 0.25)
## Colour of the flash and sparks of a parry.
@export var parry_color: Color = Color(1.0, 0.97, 0.88)
## The colour family of the open states a release ends.
@export var release_color: Color = Color(0.85, 0.45, 1.0)
## Colour of the light on a blade as a heavy strike starts to charge.
@export var charge_glow_from: Color = Color(0.35, 0.75, 1.0)
## Colour that light turns to as the charge grows.
@export var charge_glow_to: Color = Color(0.1, 0.2, 1.0)
## A heavy strike reaching full charge.
@export var charge_color: Color = Color(0.25, 0.45, 1.0)
## Both fighters freeze this long when a blow lands, is blocked or is parried.
@export var hit_stop: float = 0.03
## A heavy strike or guard break freezes longer and shakes the camera (strength in metres).
@export var heavy_hit_stop: float = 0.08
## Seconds both freeze when a heavy strike lands on the body. A step below a parry.
@export var heavy_landed_hit_stop: float = 0.1
## Degrees a heavy strike that lands knocks the body off balance. Only drawn.
@export var heavy_landed_recoil: float = 34.0
## Size of the ring when a blow releases someone, with a parry's ring as 1.
@export var release_ring_scale: float = 1.4
## Size of the sparks off the back of someone released.
@export var release_spray_scale: float = 1.3
## Degrees the whole body tips forward while exhausted, on top of the bend in its clip. Only drawn.
@export var exhausted_lean: float = 12.0
## How much of its height an exhausted fighter sinks with each breath. Only drawn.
@export var exhausted_breath: float = 0.12
## Breaths a second while exhausted.
@export var exhausted_breath_rate: float = 1.8
## A hit that takes someone out of a long stagger or exhaustion knocks them this far (metres).
@export var knockback_distance: float = 2.2
## A block of a light blow: felt, but less than a parry.
@export var block_hit_stop: float = 0.08
## Camera shake on a block of a light blow, in metres.
@export var block_shake: float = 0.06
## Degrees a blocker's body is jolted back. Only drawn.
@export var block_recoil: float = 18.0
## Size of the flash and sparks of a block, as a share of a parry's.
@export var block_spark_scale: float = 0.55
## A blow that punishes someone recovering or exhausted.
@export var punish_hit_stop: float = 0.11
## A riposte that lands is felt more than any other blow.
@export var riposte_hit_stop: float = 0.14
## Seconds both freeze on a parry.
@export var parry_hit_stop: float = 0.12
## Seconds both freeze on the blow that ends a round.
@export var final_hit_stop: float = 0.3
## Degrees a light hit knocks the body off balance. Only drawn.
@export var recoil: float = 14.0
## Seconds to recover balance after a light hit.
@export var recoil_time: float = 0.25
## Degrees of the same for a heavy, counter, guard break or final blow.
@export var heavy_recoil: float = 28.0
## Seconds to recover balance after a big blow or being parried.
@export var heavy_recoil_time: float = 0.5
## Degrees a parried attacker is thrown off balance. Only drawn.
@export var parry_recoil: float = 40.0
## Camera shake on a parry, in metres.
@export var parry_shake: float = 0.08
## Width of a parry's flash, in metres. Other flashes are a share of it.
@export var flash_size: float = 0.7
## Seconds a contact flash lasts.
@export var flash_time: float = 0.12
## How fast sparks fly, in metres per second.
@export var spark_speed: float = 7.0
## Seconds sparks live.
@export var spark_time: float = 0.4
## Hit flash of a light blow, as a share of a parry's. Full-size blows are 1.
@export var light_hit_scale: float = 0.7
## Hit flash of a heavy, punishing or open blow, as a share of a parry's.
@export var heavy_hit_scale: float = 0.85
## The final blow's flash lingers.
@export var final_flash_time: float = 0.35
## Colour of the dust off the floor.
@export var dust_color: Color = Color(0.78, 0.72, 0.62)
## Radius of the largest dust puffs, in metres.
@export var dust_size: float = 0.18
## How fast dust spreads, in metres per second.
@export var dust_speed: float = 4.0
## Seconds dust lasts.
@export var dust_time: float = 0.45
## Dust of a jump landing or heavy step, as a share of the full puff.
@export var small_dust_scale: float = 0.55
## Metres the loser of a round is thrown.
@export var thrown_distance: float = 3.0
## Metres high the loser flies.
@export var thrown_height: float = 0.7
## Seconds until the loser lands.
@export var thrown_time: float = 0.55
## Camera shake on a heavy strike or guard break, in metres.
@export var heavy_shake: float = 0.12
## Camera shake on a counter or full charge, in metres.
@export var riposte_shake: float = 0.18
## Seconds a camera shake takes to die out.
@export var shake_time: float = 0.25
## The swoosh starts this long before the hit, or with the swing if the wind-up is shorter.
@export var swoosh_lead: float = 0.12
## Degrees the attacker's blade is knocked back by a block.
@export var block_bounce: float = 55.0
## Degrees the attacker's blade is knocked back by a parry.
@export var parry_bounce: float = 125.0

@export_group("Sound")
## Loudness of every sound. 1 is the file as it is.
@export var volume_all: float = 1.0
## Loudness of a light swing. 1 is the file as it is.
@export var volume_swing: float = 0.79
## Loudness of a heavy swing or leap. 1 is the file as it is.
@export var volume_heavy_swing: float = 1.0
## Loudness of a dodge. 1 is the file as it is.
@export var volume_dodge: float = 0.35
## Loudness of a jump. 1 is the file as it is.
@export var volume_jump: float = 0.4
## Loudness of a blade on a body. 1 is the file as it is.
@export var volume_hit: float = 1.0
## Loudness of a blade on a guard. 1 is the file as it is.
@export var volume_blocked: float = 1.0
## Loudness of the metal of a parry. 1 is the file as it is.
@export var volume_parried: float = 1.0
## Loudness of a guard giving way. 1 is the file as it is.
@export var volume_guard_break: float = 1.0
## Loudness of the struck one reeling. 1 is the file as it is.
@export var volume_stagger: float = 0.63
## Loudness of a blow that releases. 1 is the file as it is.
@export var volume_release: float = 1.0
## Loudness of the parry bell. 1 is the file as it is.
@export var volume_riposte: float = 1.0
## Loudness of a counter's swing. 1 is the file as it is.
@export var volume_riposte_swing: float = 1.0
## Loudness of a counter's contact. 1 is the file as it is.
@export var volume_riposte_hit: float = 1.0
## Loudness of the chime of a full charge. 1 is the file as it is.
@export var volume_charge_full: float = 1.0
## Loudness of giving out. 1 is the file as it is.
@export var volume_exhausted: float = 1.0
## How much quieter (dB) the swing and contact of a light blow are than a full charge's.
@export var sound_weight_db: float = 5.0
## How much deeper a full charge sounds, as a share of the pitch.
@export var sound_weight_pitch: float = 0.2
## Share of the sound that echoes back. Too much turns blows muddy.
@export var echo_amount: float = 0.04
## How large the echoing space sounds, 0 to 1.
@export var echo_size: float = 0.18
## How fast the echo loses its brightness, 0 to 1.
@export var echo_damping: float = 0.8
@export_group("Movement")
## Share of walking speed when backing straight away from the opponent.
@export var retreat_scale: float = 0.65

@export_group("Controls and rounds")
## Seconds a press is remembered until the fighter can act on it.
@export var input_buffer: float = 0.15
## Jump this soon after an attack press turns the swing into a leap.
@export var leap_press_gap: float = 0.1
## How fast a fighter turns. Higher snaps round sooner.
@export var turn_speed: float = 10.0
## Seconds between a round ending and the next starting.
@export var round_pause: float = 2.0

@export_group("Camera")
## Metres the camera sits behind you.
@export var camera_distance: float = 4.0
## Metres the camera sits above the floor.
@export var camera_height: float = 2.6
## Metres the camera sits to the side, over your shoulder.
@export var camera_shoulder: float = 1.5

@export_group("Opponent")
## In the practice modes, how long it stands before it is exhausted or broken again.
@export var ai_practice_gap: float = 1.5
## The avoidant opponent turns along the wall this far from the middle of the arena (metres).
@export var ai_flee_wall: float = 7.0
## Seconds before the opponent notices what you do. Lower is harder.
@export var ai_reaction: float = 0.22
## Share of your attacks it defends against, by blocking or dodging.
@export var ai_defend_chance: float = 0.6
## Share of the opponent's blocks that are timed as parries.
@export var ai_parry_chance: float = 0.25
## When the opponent presses a parry: this share of the parry window before the hit.
@export var ai_parry_timing: float = 0.5
## About how many times a second it decides to attack, once free to.
@export var ai_attack_rate: float = 1.3
## Seconds the opponent holds back at round start and after it swings or is staggered.
@export var ai_wait: float = 0.6
## Share of its attacks that are heavy.
@export var ai_heavy_share: float = 0.3
## Share of the opponent's heavy swings it holds back, for up to the longest charge.
@export var ai_charge_share: float = 0.5
## How many of its recent blows the opponent judges your parrying by.
@export var ai_adapt_memory: float = 6.0
## Share of those blows parried at which it has changed as far as it goes.
@export var ai_adapt_full: float = 0.4
## Share of heavy attacks it grows towards as you parry more.
@export var ai_adapt_heavy_share: float = 0.7
## Share of heavies it holds back, grown towards in the same way.
@export var ai_adapt_charge_share: float = 0.85
## Share of the opponent's landed light swings it follows with a second.
@export var ai_chain_share: float = 0.35
## Share of the opponent's parries it answers with a riposte.
@export var ai_riposte_share: float = 0.6
## Share of those ripostes held back by the delay, to catch an early dodge.
@export var ai_riposte_delay_share: float = 0.5
## Seconds it holds back a delayed counter.
@export var ai_riposte_delay: float = 0.2
## How long the opponent presses on after you dodge out of its parry.
@export var ai_chase_time: float = 1.0
## Share of your parries the opponent tries to dodge out of, up to the spread after it opens.
@export var ai_escape_share: float = 0.6
## Random extra seconds before it dodges out of your parry.
@export var ai_escape_spread: float = 0.12
## Share of the opponent's defences that are dodges.
@export var ai_dodge_share: float = 0.25
## How often per second the opponent leaps while it could, from outside arm's length.
@export var ai_leap_rate: float = 0.8
## Metres inside its longest leap the opponent starts from, so that backing off does not escape it.
@export var ai_leap_spare: float = 1.0
