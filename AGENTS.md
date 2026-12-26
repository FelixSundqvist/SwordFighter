# Melee duel prototype

Godot 4.8, GDScript.
The shared workflow (rules, playtest first, delegating, review, commits) is in addons/workbench/WORKFLOW.md. Read it; this file adds what is this game's own.
@addons/workbench/WORKFLOW.md

## Rules
- This is a standalone personal project. Keep notes and decisions in DESIGN.md and DECISIONS.md; write nothing about it outside this repository, including agent memory.
  Changes to the shared workflow go in `addons/workbench/`, with nothing about this game in them.
- Gameplay numbers here: speed, stamina, damage, timings.
- Read assets/MODELS.md before making or changing a 3D model.
- CREDITS.md also lists which clips are in use and what the game changes in them: keep it current.
- `references/` is sorted by topic and weapon. Read it before designing posture, cuts, movement or effects.
- New fighter state goes in the debug overlay, and a fight must replay from its seed.
- Start a chosen fight (the options also work after the screenshot arguments): `tools/play.sh --opponent=riposte --you=shield --them=katana --distance=2 --seed=7`
  Add `--tune=impact` to open the tuning menu on a category (the start of its title), `--nodie` so neither fighter can die.
- Checking tools, for step 3 of Playtest first; how to run each is at the top of its file:
  `tools/screenshot.gd` for a visual change, `tools/stances.gd` to compare resting poses, `tools/compare.gd` for a moving side-by-side of stance and cut variants, `tools/capture_swing.gd` for swing motion, hit, block or parry,
  `tools/balance.gd` for lopsided combat numbers or AI (computer against computer; it does not judge feel).

## Structure
- Player and AI drive the same fighter: `input/` and `ai/` only send commands.
- Loadouts are data files, not copies of the fighter code.
- Variants here are weapons, opponents and arenas.
- A variant carries its own differences; code does not check which variant it is to pick them.
- Create a folder when its first file needs it.

## Playtesting
- Hand over fights as `tools/play.sh <start options>`, which keeps the fight log out of the chat.
- Logs of the last five runs: newest file in `~/Library/Application Support/Godot/app_userdata/Melee Duel Prototype/logs/`. Checks log to `build/check.log` instead.
- M stops the fight and takes a mark; every one is kept in `build/marks.txt`. N is for the user's own notes, in `build/notes.txt`.
- Also no swing captures or balance runs on a first version.
- At step 3, reread COMBAT_FEEL.md with PLAN.md, and add what still needs playing to the tuning list.
