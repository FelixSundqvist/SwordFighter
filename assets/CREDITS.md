# Asset credits

| Asset | Source | License | Added |
|---|---|---|---|
| Impact Sounds (`kenney_impact_sounds/`) | https://kenney.nl/assets/impact-sounds | CC0 | 2026-12-23 |
| KayKit Character Animations (`kaykit_character_animations/`), for its mannequin, idle, movement and melee clips | https://kaylousberg.itch.io/kaykit-character-animations | CC0 | 2026-12-25 |
| RPG Audio (`kenney_rpg_audio/`) | https://kenney.nl/assets/rpg-audio | CC0 | 2026-12-23 |

Only the files the game uses are kept. They are renamed to snake_case, otherwise unchanged.

Every folder in `assets/` but `ai/` has a row above; `tools/check.sh` fails without one.
When the game starts using a clip, or changes anything as it runs, update the lists below.

## Clips in use

| File in `kaykit_character_animations/` | Used | Changed while the game runs |
|---|---|---|
| `rig_medium_general.glb` | the mannequin, `Idle_A`, `Hit_A`, `Hit_B` | the mannequin is shrunk and painted one plain colour |
| | `Death_A`, `Death_B` for the falls | only the falling part, travel over the floor removed |
| | `Death_B` for exhaustion | only the doubled-over part, played back and forth as a breath |
| `rig_medium_movement_basic.glb` | `Walking_A`, `Running_A` | |
| | `Jump_Full_Short` | from the push off; height and travel removed |
| `rig_medium_movement_advanced.glb` | `Walking_Backwards`, `Running_Strafe_Left`, `Running_Strafe_Right` | |
| | `Dodge_Forward`, `Dodge_Backward`, `Dodge_Left`, `Dodge_Right` | travel over the floor removed |
| `rig_medium_combat_melee.glb` | `Melee_1H_Attack_Slice_Diagonal` | also mirrored, for the cut from the other side |
| | `Melee_1H_Attack_Slice_Horizontal` for the heavy attack | mirrored |
| | `Melee_1H_Attack_Jump_Chop` for the leap | from the push off to the crouch; height and travel removed |

All clips are replayed at our own speeds, and the arms are bent to hold the weapons.
The sounds in the two Kenney folders are used as they are, at our own level and pitch.
