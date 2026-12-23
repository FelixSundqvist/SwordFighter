# Logbook

Melee duel game prototype (working title: none yet).

## Decided

### 2026-12-23
- Melee weapon fighting game that feels like a real duel.
- Third-person camera.
- Simple stamina system. Over-attacking has a cost and leaves openings that a defensive player can use.
- Single player against AI, or 2-4 player multiplayer.
- Engine: Godot 4.
- Targets: Mac and PC, consoles later. Accepted trade-off: Godot has no official console export.
- No AI-generated assets. Prototype assets come from royalty-free sources or asset stores; check each license.
- Version control: git.
- Two loadouts:
  - Sword only: more agile and offensive, stricter parry and defense timing, more chip damage when defending.
  - Sword and shield: slower, less chip damage when defending.
- Blocking takes minor chip damage.
- A duel goes to the first fighter with 2 round wins.
- Speed and other game values must be easy to change, in real time.
- Follow current Godot standards.
- Semantic commits, one domain per commit, no authorship trailers.

## Folder structure (decided 2026-12-23)
```
fighter/          fighter scene, movement, attacks, stamina, health
  states/         idle, attack, block, stagger (one script each)
  loadouts/       sword_only.tres, sword_shield.tres
input/            player control
ai/               computer opponent
duel/             round rules, first to 2 wins
arena/            level, lighting
camera/           third-person camera
ui/               health and stamina bars, menus
tuning/           shared game values, live slider panel
assets/           third-party only, one folder per pack with its license
tests/            checks for stamina, damage and round logic
tools/            check script, git hooks
```

- Player and AI drive the same fighter: `input/` and `ai/` only send commands.
- Loadouts are data files, not copies of the fighter code.
- Create a folder when its first file needs it.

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

## Asset log
| Asset | Source | License | Added |
|---|---|---|---|
