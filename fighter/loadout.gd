class_name Loadout
extends Resource
## Numbers that differ between weapon setups. Times are in seconds.

@export var has_shield: bool = false
@export var move_speed: float = 4.5
@export var block_move_scale: float = 0.5
@export var reach: float = 1.8
## The visible strike: the blade gathers speed, snaps into the hit, then follows through.
@export var swing_time: float = 0.16
@export var snap_time: float = 0.05
@export var follow_time: float = 0.05
## Share of the arc covered before the snap. The hit is always at half.
@export var swing_share: float = 0.15
## ease() curve of the pull-back: below 1 moves early and then holds.
@export var windup_ease: float = 0.35
@export var arc_degrees: float = 100.0
@export var parry_window: float = 0.15
@export var chip_fraction: float = 0.2
@export var cancel_fraction: float = 0.5
@export var whiff_recovery: float = 0.25
@export var blocked_recovery: float = 0.2
@export var light_windup: float = 0.45
@export var light_active: float = 0.12
@export var light_recovery: float = 0.35
@export var light_damage: float = 15.0
@export var light_cost: float = 15.0
@export var light_block_drain: float = 10.0
@export var heavy_windup: float = 0.6
@export var heavy_active: float = 0.15
@export var heavy_recovery: float = 0.6
@export var heavy_damage: float = 30.0
@export var heavy_cost: float = 30.0
@export var heavy_block_drain: float = 40.0
