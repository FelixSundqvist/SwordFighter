# Design

Melee duel game prototype (working title: none yet). The game as currently designed; edit in place.

## Goal
- Melee weapon fighting game that feels like a real duel.
- Pace: fast and flowing, with longer exchanges. Accessible, with a skill ceiling.
- Main inspiration: kendo, above all for how sword hits feel.
- Third-person camera.
- Single player against AI, or 2-4 player multiplayer.
- Targets: Mac and PC, consoles later.

## Rules of play
- A duel goes to the first fighter with 2 round wins.
- Simple stamina system. Over-attacking has a cost and leaves openings that a defensive player can use.
- Blocking takes minor chip damage, which never kills.
- Loadouts:
  - Sword only: more agile and offensive, stricter parry and defense timing, more chip damage when defending.
  - Sword and shield: slower movement and attacks, less chip damage, a more forgiving parry.

## Combat, first prototype
- Attacks: light and heavy only, no directional aiming.
- Chain: a second light press during a light swing that gets through (hit or guard break) follows with a quicker cut back. Two swings at most; a miss or a block cannot chain. The second swing is quicker than a normal light attack on purpose.
- Dodge: a step with invulnerability frames; costs stamina and has a cooldown.
- Parry: press block just before the hit lands.
- Riposte: a light press within 1 s of a parry counters with a quicker cut. The parried fighter recovers fast enough to block it, but cannot parry it. Blocking is back first; dodging takes a moment longer (0.3 s after the parry).
- An opponent that passes on its riposte can still attack with a heavy.
- While a riposte is ready the blade glows gold, the screen says so with a shrinking bar, and a bell rings. The counter itself keeps the glow, is named on screen, has its own swing and contact sounds, and on contact, blocked or not, gets the longest freeze and shake.
- Commitment: a swing can be cancelled only during early wind-up, by dodging or blocking.
- Arena: octagonal, 20 m across, walled, no ring-outs.
- Camera: locked on the opponent by default, can switch to free.
- Controls: keyboard and mouse, and gamepad. Only keyboard is available for testing now.

## Constraints
- Speed and other game values must be easy to change, in real time.
- The game must be easy to debug.

## Pacing and motion
- The opponent holds back between attacks, so the player has time to act.
- It does not hold back when you are staggered or exhausted: it closes in and punishes.
- Light attacks must be slow enough to react to (wind-up 0.45 s).
- The opponent parries only some of the attacks it blocks (25%).
- Swings and dodges are not constant speed: build-up, fast action, soft finish. The curves are tunable.
- The blade whips: it trails behind the hand, then cracks forward into the hit.
- Gradient sky, dark blue above to light at the horizon.
- A sword attack reads as wind-up, swing, then a snap right before the hit. The blade is fastest just after it.
- A blade that meets a guard bounces back, further on a parry.
- Sound: a swoosh per swing, and distinct sounds for a hit, block, parry and guard break.
- A landed, blocked or parried blow freezes both fighters briefly (hit-stop).
- Heavy strikes and guard breaks freeze longer and shake the camera.

## Stamina, starting rules (implemented, to be tuned by playing)
- Attacks cost stamina; heavy attacks cost more.
- A missed or blocked attack has a longer recovery (the opening).
- Blocking a light hit costs less than attacking. A parry costs nothing and staggers the attacker.
- Stamina returns when idle. Blocking while still is free; moving while blocking drains it very slightly, and running out this way exhausts.
- Running out of stamina: the current action finishes, then nothing works for 1 second. Being hit does not shorten it.
- A block that loses its last stamina breaks instead (stagger, no extra exhaustion).
- A blocked attack costs the attacker the same stamina again.
- Against turtling: heavy attacks drain a lot of stamina from a blocker.
- Only a fresh press of block can parry. Holding it through an attack or dodge does not, and tapping repeatedly does not re-arm it.

## Debug tools (debug builds only)
Keys 1 overlay, 2 hitboxes, 3 tuning sliders (in categories that open on click; a message confirms saving), 4 opponent mode (normal, idle, attack only, block only, riposte: never attacks first, parries and counters), 5 your loadout, 6 opponent loadout, P pause, I step, O slow motion. State changes and hits are printed to the output log.

## Proposed, not decided
- Start as 1v1.

## Open
- Other weapons than the sword.
- Whether local multiplayer uses split screen or a shared camera.
- Online multiplayer: later, if at all.
