# Sound brief

What each sound is for and what to aim at when making it again by hand. The current ones are placeholders or stock files; match the aim, not the file.

## The aim
- Sound plays along with the fight: you can follow an exchange with your eyes closed and know what was thrown, whether it landed, and who is open.
- Airy and soft for movement; solid for contact.
- The loudest moment of a sound falls on the moment it describes.
- Loudness and depth follow importance: moving is quiet, a light blow is middling, heavy, charged and release are biggest.
- Repeats never sound identical. Cues that must be recognised at once (bells, full charge, giving out) stay the same every time.
- One place: only a trace of arena echo, or blows turn muddy. Deliver the files dry; the game adds it.

## Files
- Mono, 44.1 kHz WAV (or OGG), no silence before the start, peak a little below full.
- Make every file about equally loud. The game sets the mix.

## Movement
| Player | Moment | Aim for | Length | Loudest at | Now |
|---|---|---|---|---|---|
| `Swing` | just before a light blow lands | light cloth and air, quick | under 0.3 s | about 0.12 s, the hit | stock cloth, three takes |
| `HeavySwing` | just before a heavy or leap lands | a fuller, lower whoosh rising into the blow | 0.35 s | 0.12 s, the hit | air rising from about 200 to 900 Hz |
| `Dodge` | a dodge sets off | a short breath of air, falling | 0.2 s | 0.04 s | air falling from 1500 to 500 Hz |
| `Jump` | leaving the ground | a small rising whoosh | 0.25 s | 0.07 s | air rising from 400 to 1600 Hz |

## Contact
| Player | Moment | Aim for | Length | Now |
|---|---|---|---|---|
| `Hit` | a blade reaches a body | a blunt, weighty thud with a sharp front | under 0.4 s | stock punch, five takes |
| `Blocked` | a blade meets a guard | solid metal, short, dead | under 0.4 s | stock metal, medium |
| `Parried` | a parry | brighter, harder metal that rings | about 0.5 s | stock metal, heavy |
| `GuardBreak` | a guard gives way | a crash, clearly worse than a block | about 0.6 s | stock plate |
| `Stagger` | the struck one reels, under the blow | a dull low body thud, felt more than heard | 0.3 s | falling air and a tone from 140 to 70 Hz |
| `Release` | a blow ends an exhaustion, long stagger or parry | a burst opening outward with a deep thump: the biggest of the everyday blows | 0.5 s | air opening from 300 to 2600 Hz over a tone from 200 to 60 Hz |

## Cues
| Player | Moment | Aim for | Now |
|---|---|---|---|
| `Riposte`, `RiposteTheirs` | a parry; lower when you are the one parried | one clear bell that cuts through | stock bell, lower for yours |
| `RiposteSwing` | just before a counter lands | a blade drawn: thin, sharp | stock knife draw |
| `RiposteHit` | a counter's contact | a deep gong under the blow | stock bell |
| `ChargeFull` | a charge becomes full | a small high chime | stock bell, raised |
| `Exhausted`, `ExhaustedYours` | giving out: the opening is here | a quick bass drop; lower for yours | tone falling from 240 to 75 Hz in about 0.1 s, 0.55 s long |

## Where the settings are
- In the tuning menu, under "Sound" (start option `--tune=sound`): the level of each sound and of all of them, how much weight changes loudness and pitch, and the echo. How early a swing starts, `swoosh_lead`, is under "Impact and feel".
- Variation between repeats and which file each uses: `audio/duel_audio.tscn`.
- A weapon or shield can use its own file for any sound: `sounds` in its loadout.

## Replacing a sound
Put the file in `assets/` (third-party, with its licence in `assets/CREDITS.md`) or your own folder, point the player in `duel_audio.tscn` at it, and delete the placeholder it replaces with its row in `assets/AI_ASSETS.md`.
