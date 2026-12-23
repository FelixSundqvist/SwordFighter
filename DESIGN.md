# Design

Melee duel game prototype (working title: none yet). The game as currently designed; edit in place.

## Goal
- Melee weapon fighting game that feels like a real duel.
- Third-person camera.
- Single player against AI, or 2-4 player multiplayer.
- Targets: Mac and PC, consoles later.

## Rules of play
- A duel goes to the first fighter with 2 round wins.
- Simple stamina system. Over-attacking has a cost and leaves openings that a defensive player can use.
- Blocking takes minor chip damage.
- Loadouts:
  - Sword only: more agile and offensive, stricter parry and defense timing, more chip damage when defending.
  - Sword and shield: slower, less chip damage when defending.

## Constraints
- Speed and other game values must be easy to change, in real time.

## Proposed, not decided
- Start as 1v1.
- Stamina rules:
  - Attacks cost stamina; heavy attacks cost more.
  - A missed or blocked attack has a longer recovery (the opening).
  - Blocking costs less than attacking. A well-timed parry costs nothing and staggers the attacker.
  - Stamina returns quickly when idle, slowly while blocking.
  - At zero stamina you cannot attack, and a block breaks.
  - Against turtling: heavy attacks drain a lot of stamina from a blocker.
- First milestone: capsule fighters, one player against a simple opponent.

## Open
- Other weapons than the sword.
- Whether local multiplayer uses split screen or a shared camera.
- Online multiplayer: later, if at all.
