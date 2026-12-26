# Melee duel prototype

Godot 4.8, GDScript. Read DESIGN.md before answering any question about design or rules, not only before changing code. "Don't do anything yet" means change nothing; reading is still expected. Say what the doc already covers before suggesting anything. When a decision is kept, update DESIGN.md and add an entry to DECISIONS.md.
Read DECISIONS.md before changing something already settled.
PLAN.md holds what is next: read it before starting work, and update it when work is done, added or dropped, or when a change makes a line outdated.

## Rules
- This is a standalone personal project. Keep notes and decisions in DESIGN.md and DECISIONS.md; write nothing about it outside this repository, including agent memory.
- Use current Godot 4 APIs; do not use Godot 3 syntax. When unsure, search the class reference with `grep -r <name> build/godot_docs`.
  If it is missing or Godot was updated: `mkdir -p build/godot_docs && touch build/.gdignore && godot --headless --doctool build/godot_docs`.
- Typed GDScript only. Follow the official GDScript style guide.
- Files and folders in snake_case. Group by feature.
- Gameplay numbers (speed, stamina, damage, timings) live in Resource files, never as constants in scripts.
  They must be adjustable while the game runs.
- AI-generated art, sound, music and models are prototype placeholders only; none ship. Each lives in `assets/ai/<asset_name>/`,
  every file named `ai_*`, with a row in assets/AI_ASSETS.md. Edited by hand, it is still AI-generated. Shapes drawn by code are not.
- Read assets/MODELS.md before making or changing a 3D model.
- Before making a character or an animation from scratch, look for a CC0 one and offer it.
- Third-party assets get one folder per pack, with its license file, and a row in assets/CREDITS.md naming the license.
  CREDITS.md also lists which clips are in use and what the game changes in them: keep it current.
- Downloaded packs wait in `asset_library/` (ignored by git and Godot): look there first, and copy only the files being tried into `assets/`.
- Other games are inspiration only, and must not be identifiable. Take the general principle, then find our own version of it.
  Never use their art, sounds, assets, names, signature effects or looks, or exact numbers. Never write down a title, character, link,
  measurement or recognisable description of a source: not in files, code, commit messages or chat replies.
  The one exception is `references/` (ignored by git and Godot): the user's pictures and links, sorted by topic and weapon, each with
  a line on the general idea to take. Read it before designing posture, cuts, movement or effects. Nothing that identifies a source leaves it.
- Commit `.uid` and `.import` files.
- Make behaviour visible: show new fighter state in the debug overlay, `push_error` on impossible states, seed randomness so a fight can be replayed.
- Run `tools/check.sh` before saying a change works. It does not test how the game feels.
  Needs `uv tool install 'gdtoolkit==4.*'`; fix formatting with `gdformat <file>`.
- Start a chosen fight (the options also work after the screenshot arguments): `tools/play.sh --opponent=riposte --you=shield --them=katana --distance=2 --seed=7`
  Add `--tune=impact` to open the tuning menu on a category (the start of its title), `--nodie` so neither fighter can die.
- Checking tools, for step 3 of Playtest first; how to run each is at the top of its file:
  `tools/screenshot.gd` for a visual change, `tools/stances.gd` to compare resting poses, `tools/compare.gd` for a moving side-by-side of stance and cut variants, `tools/capture_swing.gd` for swing motion, hit, block or parry,
  `tools/balance.gd` for lopsided combat numbers or AI (computer against computer; it does not judge feel).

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

## Structure
- Player and AI drive the same fighter: `input/` and `ai/` only send commands.
- Loadouts are data files, not copies of the fighter code.
- Give each value or asset a default, and let a variant (weapon, opponent, arena) override only what differs. Never copy the whole set.
- A variant carries its own differences; code does not check which variant it is to pick them.
- Create a folder when its first file needs it.

## Playtest first
The user judges changes by playing, so get each one to them quickly.
1. Build the smallest version that can be played, run `tools/check.sh`, and hand over the start command with a line or two on what to try.
   No screenshots, swing captures, balance runs, simulations or review yet, unless something looks broken or the user asks.
   Before describing how a new curve or formula behaves, print its values at a few points.
   For something judged by taste, such as a sound, make about three clearly different variants to compare.
   Hand over fights as `tools/play.sh <start options>`, which keeps the fight log out of the chat.
2. Adjust from what they say, the same quick way. Read the log of their run yourself, before starting Godot again (only the last five runs are kept):
   newest file in `~/Library/Application Support/Godot/app_userdata/Melee Duel Prototype/logs/`. Checks log to `build/check.log` instead.
   M stops the fight and takes their note on what felt wrong; `build/marks.txt` keeps every one.
   N is for their own notes, in `build/notes.txt`: do not act on those unless they ask.
   When they are back from playing, read the new marks, find what happened just before each in the log, and suggest a fix for each before changing anything.
3. When they want to keep it: add the missing tests, update DESIGN.md and DECISIONS.md, look at visual changes, then commit.
   Reread all of PLAN.md and COMBAT_FEEL.md against the change, not only the finished item: fix lines it makes outdated,
   and add what still needs playing to the tuning list.

## Delegate
Send web research, long logs and searches across many files to the `scout` agent, without asking. Do single lookups yourself.
Check anything it reports before changing code because of it.

## Review
The `reviewer` agent (no prior context) reviews only a finished larger feature, once, at step 3, or when the user asks. Not tuning, small changes or fixes.
It checks the diff against CODING_STANDARDS.md and DESIGN.md: the rules the change touches still hold, `(not built)` markers are current,
and PLAN.md has no finished or outdated items. Fix or report what it finds.

## Commits
- One domain per commit.
- When agents work one after another, check and commit each agent's work before the next one starts. No need to ask; never push.
- Once per clone: `git config core.hooksPath tools/hooks`.
