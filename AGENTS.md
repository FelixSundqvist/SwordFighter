# Melee duel prototype

Godot 4.8, GDScript. Read DESIGN.md first. On each new decision, update DESIGN.md and add an entry to DECISIONS.md.
Read DECISIONS.md before changing something already settled.
PLAN.md holds what is next: read it before starting work, and update it when work is done, added or dropped.

## Rules
- This is a standalone personal project. Keep notes and decisions in DESIGN.md and DECISIONS.md; write nothing about it outside this repository, including agent memory.
- Use current Godot 4 APIs; do not use Godot 3 syntax. When unsure, search the class reference with `grep -r <name> build/godot_docs`.
  If it is missing or Godot was updated: `mkdir -p build/godot_docs && touch build/.gdignore && godot --headless --doctool build/godot_docs`.
- Typed GDScript only (untyped declarations are errors). Follow the official GDScript style guide.
- Files and folders in snake_case. Group by feature, following Folder structure below.
- Gameplay numbers (speed, stamina, damage, timings) live in Resource files, never as constants in scripts.
  They must be adjustable while the game runs.
- No AI-generated art, sound, music or models. Log every third-party asset and its license in assets/CREDITS.md.
- Commit `.uid` and `.import` files. Never commit `.godot/`.
- Make behaviour visible: show new fighter state in the debug overlay, `push_error` on impossible states, seed randomness so a fight can be replayed.
- Run `tools/check.sh` before saying a change works. It does not test how the game feels.
  Needs `uv tool install 'gdtoolkit==4.*'`; fix formatting with `gdformat <file>`.
- After a visual change, take a screenshot and look at it (opens a window briefly, 120 physics frames = 1 s):
  `godot --path . --script res://tools/screenshot.gd -- build/shot.png [frames] [panel]`
- Start a chosen fight (also works after the screenshot arguments): `godot --path . -- --opponent=riposte --you=shield --them=sword --distance=2 --seed=7`
- After changing swing motion, hit, block or parry, capture one swing and look at it (opens a window; `light`, `heavy` or `leap`, then start options):
  `godot --path . --fixed-fps 120 --script res://tools/capture_swing.gd -- build/swing.png light --opponent=block_only`
- After changing combat numbers or AI, look for lopsided results with computer against computer (start options work; 200 duels by default). It does not judge feel:
  `godot --headless --path . --script res://tools/balance.gd -- [duels] --you=shield --them=sword`

## Sources of truth
| Kind of fact | Owner |
|---|---|
| Intent and rules | DESIGN.md |
| Tunable numbers | `.tres` files and their script defaults |
| Why | DECISIONS.md (history, may be outdated) |
| What is next | PLAN.md |
| How to work here | this file and `tools/check.sh` |

- Unmarked DESIGN.md lines describe the game now; if code or tests differ, that is a bug. `(not built)` lines are agreed but missing.
- If intent is unclear or a rule looks wrong, report it and ask. Never silently change one side to match the other.
- Only the user changes intent. Remove `(not built)` in the change that builds it.

## Folder structure
```
fighter/          fighter scene, movement, attacks, stamina, health
  states/         one script per fighter state
  loadouts/       sword_only.tres, sword_shield.tres
input/            player control
ai/               computer opponent
duel/             round rules, first to 2 wins
audio/            sound players for fight events
arena/            level, lighting
camera/           third-person camera
ui/               health and stamina bars, menus
tuning/           shared game values, live slider panel
assets/           third-party only, one folder per pack with its license
tests/            combat, opponent (AI) and presentation suites, frame rate comparison
tools/            check script, screenshot, swing capture and balance scripts, git hooks
```

- Player and AI drive the same fighter: `input/` and `ai/` only send commands.
- Loadouts are data files, not copies of the fighter code.
- Create a folder when its first file needs it.

## Review
Before reporting a feature as done, have a fresh agent (no prior context) review its diff against
CODING_STANDARDS.md and DESIGN.md, then fix or report what it finds.
The review also checks that the DESIGN.md rules the change touches still hold, `(not built)` markers are current,
and finished items are gone from PLAN.md.

## Commits
- Semantic commits: `type(scope): summary` (feat, fix, docs, chore, refactor, test).
- One domain per commit.
- When agents work one after another, check and commit each agent's work before the next one starts. No need to ask; never push.
- No `Co-Authored-By` or other authorship trailers.
- Once per clone: `git config core.hooksPath tools/hooks`.
