# Melee duel prototype

Godot 4.8, GDScript. Read LOGBOOK.md first; add each new decision to it.

## Rules
- This is a standalone personal project. Keep notes and decisions in LOGBOOK.md; write nothing about it outside this repository, including agent memory.
- Use current Godot 4 APIs. Check the 4.8 docs when unsure; do not use Godot 3 syntax.
- Typed GDScript only (untyped declarations are errors). Follow the official GDScript style guide.
- Files and folders in snake_case. Group by feature (`fighter/`, `arena/`), third-party files in `assets/`.
- Gameplay numbers (speed, stamina, damage, timings) live in Resource files, never as constants in scripts.
  They must be adjustable while the game runs.
- No AI-generated art, sound, music or models. Log every third-party asset and its license in LOGBOOK.md.
- Commit `.uid` and `.import` files. Never commit `.godot/`.
- Run `tools/check.sh` before saying a change works. It does not test how the game feels.

## Commits
- Semantic commits: `type(scope): summary` (feat, fix, docs, chore, refactor, test).
- One domain per commit.
- No `Co-Authored-By` or other authorship trailers.
- Once per clone: `git config core.hooksPath tools/hooks`.
