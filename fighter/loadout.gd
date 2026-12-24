class_name Loadout
extends Resource
## Numbers that differ between weapon setups. Times are in seconds.

@export var has_shield: bool = false

@export_group("Movement and reach")
@export var move_speed: float = 4.5
@export var block_move_scale: float = 0.5
@export var reach: float = 1.8
@export var arc_degrees: float = 100.0
## A swing steps this far towards an opponent out of arm's length, to catch one backing off.
@export var attack_step: float = 1.3
## The step stops this far from the other, so a fight up close does not change.
@export var attack_step_stop: float = 1.4

@export_group("Light attack")
@export var light_windup: float = 0.45
@export var light_active: float = 0.12
@export var light_recovery: float = 0.25
@export var light_damage: float = 15.0
@export var light_cost: float = 10.0
@export var light_block_drain: float = 8.0
## Wind-up of the second swing in a light chain.
@export var chain_windup: float = 0.28
## Swings in a light chain, the first included.
@export var chain_length: float = 3.0
## Wind-up of a light cut out of a dodge.
@export var dodge_windup: float = 0.32
## Wind-up of the counter after a parry.
@export var riposte_windup: float = 0.3

@export_group("Heavy attack")
@export var heavy_windup: float = 0.6
@export var heavy_active: float = 0.15
@export var heavy_recovery: float = 0.45
@export var heavy_damage: float = 30.0
@export var heavy_cost: float = 24.0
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
@export var leap_windup: float = 0.5
@export var leap_active: float = 0.12
@export var leap_recovery: float = 0.6
## After a clean hit instead: the reward for the risk.
@export var leap_clean_recovery: float = 0.1
## Added when a leap hits nothing.
@export var leap_whiff_recovery: float = 0.3
@export var leap_damage: float = 25.0
## Against an open opponent.
@export var leap_open_damage: float = 45.0
@export var leap_cost: float = 20.0
@export var leap_distance: float = 2.2
## Above 1 the leap leaves the ground slowly and speeds into the strike. 1 is even.
@export var leap_ease: float = 1.6
## Above 1 the leap flies flatter and peaks a little later. 1 is an even arc.
@export var leap_flatten: float = 3.0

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
## The dodge out of being parried.
## How long after being parried that dodge opens.
@export var parried_dodge_delay: float = 0.28
## Shorter than a normal dodge, so a late counter can still catch you.
@export var parried_dodge_distance: float = 0.6
## More than a normal dodge: the one who parried keeps an edge even if you escape.
@export var parried_dodge_cost: float = 35.0

@export_group("Jump")
@export var jump_cost: float = 15.0
@export var jump_time: float = 0.5
## Stuck on the ground this long after a jump without an attack.
@export var jump_landing: float = 0.5
## How long into a jump the leaping attack can still start.
@export var jump_attack_window: float = 0.35
## Only drawn: a jump does not carry you over a swing.
@export var jump_height: float = 0.7

@export_group("Openings and penalties")
@export var cancel_fraction: float = 0.5
@export var whiff_recovery: float = 0.15
@export var blocked_recovery: float = 0.12
## Extra stamina a blocked swing costs, as a share of its normal cost.
@export var blocked_extra_cost: float = 1.0

@export_group("Defence")
@export var parry_window: float = 0.1
@export var chip_fraction: float = 0.2

@export_group("Swing motion")
## The strike speeds up into the hit, peaks just after it, then brakes to a stop.
@export var swing_time: float = 0.2
@export var follow_time: float = 0.12
## Above 1: the higher, the later and sharper the snap into the hit.
@export var snap_power: float = 4.0
## Above 1: the higher, the faster the blade leaves the hit.
@export var follow_power: float = 3.5
## Degrees the blade trails behind the hand before it cracks forward, like a whip.
@export var whip_degrees: float = 30.0
## ease() curve of the pull-back: negative starts and stops gently.
@export var windup_ease: float = -1.8
