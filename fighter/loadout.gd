class_name Loadout
extends Resource
## Numbers that differ between weapon setups. Times are in seconds.

## What the overlay calls it.
@export var title: String = "katana"
@export var has_shield: bool = false
## Only drawn: its Blade is stretched to the reach, its Hilt is shown as modelled.
@export var model: PackedScene = preload("res://assets/ai/katana/ai_katana.glb")
## Sounds this weapon replaces, by player name in duel_audio.tscn. The rest play the default.
@export var sounds: Dictionary[String, AudioStream] = {}

@export_group("Health and stamina")
## Health a fighter starts a round with.
@export var max_health: float = 150.0
## Size of the stamina bar.
@export var max_stamina: float = 140.0
## Stamina returned per second, before the start and full shares.
@export var stamina_regen: float = 40.0
## Seconds after spending before stamina starts to return.
@export var regen_delay: float = 0.8

@export_group("Movement and reach")
## Walking speed, in metres per second.
@export var move_speed: float = 4.5
## Share of walking speed while blocking.
@export var block_move_scale: float = 0.5
## How far the blade hits, in metres.
@export var reach: float = 1.8
## Width of the arc in front that a swing hits.
@export var arc_degrees: float = 100.0
## A swing steps this far towards an opponent out of arm's length, to catch one backing off.
@export var attack_step: float = 1.3
## The step stops this far from the other, so a fight up close does not change.
@export var attack_step_stop: float = 1.4
## Metres a hit or a blocked swing shoves the other back. A parry or dodge gets none.
@export var shove_distance: float = 0.0

@export_group("Light attack")
## Seconds from press to strike. Higher is slower and easier to react to.
@export var light_windup: float = 0.45
## Seconds the blade stays dangerous.
@export var light_active: float = 0.12
## Seconds you are open after the swing.
@export var light_recovery: float = 0.25
## Health a light hit takes.
@export var light_damage: float = 15.0
## Stamina a light attack costs.
@export var light_cost: float = 10.0
## Stamina a blocker loses to a light attack.
@export var light_block_drain: float = 8.0
## Wind-up of the second swing in a light chain.
@export var chain_windup: float = 0.28
## Swings in a light chain, the first included.
@export var chain_length: float = 3.0
## Wind-up of a light cut out of a dodge.
@export var dodge_windup: float = 0.32
## Wind-up of the counter after a parry.
@export var riposte_windup: float = 0.3
## A counter started this long after the parry is a held one, and lunges.
@export var riposte_held_after: float = 0.15
## Metres a held counter can lunge, in place of attack_step, to catch an early dodge.
@export var riposte_held_step: float = 2.0

@export_group("Heavy attack")
## Seconds from press to strike. Higher is slower and easier to react to.
@export var heavy_windup: float = 0.6
## Seconds the blade stays dangerous.
@export var heavy_active: float = 0.15
## Seconds you are open after the swing.
@export var heavy_recovery: float = 0.45
## Health an uncharged heavy hit takes.
@export var heavy_damage: float = 30.0
## Stamina a heavy attack costs.
@export var heavy_cost: float = 24.0
## Stamina a blocker loses to an uncharged heavy.
@export var heavy_block_drain: float = 40.0

@export_group("Charged heavy attack")
## Damage is at its most after this long holding; holding on only hides the moment.
@export var charge_full_time: float = 0.8
## The strike is let go by itself after this long.
@export var charge_max_time: float = 1.6
## Share of move_speed for creeping forward while charging.
@export var charge_move_scale: float = 0.18
## A full charge does this many times the heavy damage.
@export var charge_damage_scale: float = 1.8
## The heavy drain on a blocker grows towards this many times. A full charge takes all stamina.
@export var charge_drain_scale: float = 1.8

@export_group("Leaping attack")
## Seconds in the air before the leap strikes.
@export var leap_windup: float = 0.5
## Seconds the blade stays dangerous.
@export var leap_active: float = 0.12
## Seconds you are open after a leap that did not land clean.
@export var leap_recovery: float = 0.6
## After a clean hit instead: the reward for the risk.
@export var leap_clean_recovery: float = 0.1
## Added when a leap hits nothing.
@export var leap_whiff_recovery: float = 0.3
## Health a leap takes.
@export var leap_damage: float = 25.0
## Health a leap takes from an open opponent.
@export var leap_open_damage: float = 45.0
## Stamina the leap costs, on top of the jump.
@export var leap_cost: float = 20.0
## Metres a leap carries you forward.
@export var leap_distance: float = 2.2
## Above 1 the leap leaves the ground slowly and speeds into the strike. 1 is even.
@export var leap_ease: float = 1.6
## Above 1 the leap flies flatter and peaks a little later. 1 is an even arc.
@export var leap_flatten: float = 3.0

@export_group("Dodge")
## Stamina a dodge costs.
@export var dodge_cost: float = 25.0
## Seconds a dodge lasts.
@export var dodge_time: float = 0.35
## Seconds from the start of a dodge in which nothing can hit you.
@export var dodge_iframes: float = 0.22
## Metres a dodge covers.
@export var dodge_distance: float = 2.5
## Above 1 gives the dodge a short build-up.
@export var dodge_buildup: float = 1.5
## Above 1 makes the dodge burst and then settle.
@export var dodge_snap: float = 3.0
## Seconds after a dodge starts before you can dodge again.
@export var dodge_cooldown: float = 0.8
## A light press this soon after a dodge ends is still the quick cut out of it.
@export var dodge_attack_window: float = 0.2
## Seconds after being parried before you can dodge out.
@export var parried_dodge_delay: float = 0.28
## More than a normal dodge: the one who parried keeps an edge even if you escape.
@export var parried_dodge_cost: float = 35.0

@export_group("Jump")
## Stamina a jump costs.
@export var jump_cost: float = 15.0
## Seconds in the air.
@export var jump_time: float = 0.5
## Stuck on the ground this long after a jump without an attack.
@export var jump_landing: float = 0.5
## How long into a jump the leaping attack can still start.
@export var jump_attack_window: float = 0.35
## Only drawn: a jump does not carry you over a swing.
@export var jump_height: float = 0.7

@export_group("Openings and penalties")
## Share of the wind-up in which a swing can still be cancelled.
@export var cancel_fraction: float = 0.5
## Extra seconds you are open after a swing that hits nothing.
@export var whiff_recovery: float = 0.15
## Extra seconds you are open after your swing is blocked.
@export var blocked_recovery: float = 0.12
## Extra stamina a blocked swing costs, as a share of its normal cost.
@export var blocked_extra_cost: float = 1.0

@export_group("Defence")
## Seconds after pressing block in which a hit is parried. Higher is easier.
@export var parry_window: float = 0.1
## Share of the damage that still gets through a block.
@export var chip_fraction: float = 0.2

@export_group("Stance")
## Only drawn. Sword angle at rest; negative is to the left. Swings start and end here.
@export var rest_angle: float = 35.0
## Only drawn. Degrees the sword is raised at rest.
@export var rest_pitch: float = 30.0
## Only drawn. Metres the sword hand sits from the middle at rest: right, up, back.
@export var rest_offset: Vector3 = Vector3(0.28, -0.4, 0.0)
## Only drawn. Metres the sword hand moves at the top of a leap's wind-up: right, up, back.
@export var leap_grip: Vector3 = Vector3(0.0, 0.3, 0.0)
## Only drawn. Where the shield is held when not blocking.
@export var shield_rest: Vector3 = Vector3(-0.28, 1.0, -0.42)
## Only drawn. Degrees the resting shield is turned outwards.
@export var shield_rest_yaw: float = 25.0

@export_group("Swing motion")
## Only drawn: how thick the blade is.
@export var blade_thickness: float = 1.0
## The strike speeds up into the hit, peaks just after it, then brakes to a stop.
@export var swing_time: float = 0.2
## Seconds the blade takes to brake after the hit. Only drawn.
@export var follow_time: float = 0.12
## Above 1: the higher, the later and sharper the snap into the hit.
@export var snap_power: float = 4.0
## Above 1: the higher, the faster the blade leaves the hit.
@export var follow_power: float = 3.5
## Degrees the blade trails behind the hand before it cracks forward, like a whip.
@export var whip_degrees: float = 30.0
## Share of the full sideways sweep a light cut takes; less leaves it steeper.
@export var cut_sweep: float = 1.0
## Degrees the blade is raised where a light cut is drawn back.
@export var cut_raise: float = 25.0
## Degrees the blade is lowered where a light cut ends.
@export var cut_drop: float = 15.0
## How far the hands move out to the drawing side and up, and the other way by the end.
@export var cut_hands: Vector2 = Vector2(0.1, 0.0)
## ease() curve of the pull-back: negative starts and stops gently.
@export var windup_ease: float = -1.8
