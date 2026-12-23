# Decisions

Append only. To change a decision, add a new entry naming the one it replaces.
Format: decision, then reason and rejected options where they were given.

## 2026-12-23
- **Godot 4, not Unreal.** Scenes and scripts are text an agent can edit, and it runs comfortably on the development Mac. Accepted: no official console export.
- **Third-person camera.** The game should feel like a real duel.
- **Stamina system.** Over-attacking should cost something and give defensive players an advantage.
- **No AI-generated assets.** Royalty-free sources or asset stores only; check each license.
- **Git for version control.** Semantic commits, one domain per commit, no authorship trailers.
- **Two loadouts:** sword only, and sword with shield.
- **First to 2 round wins** takes a duel. Rejected: exactly 2 rounds.
- **No Godot MCP server for now.** The ones found are third-party and the terminal is enough.
- **Folders grouped by feature.** Listed in AGENTS.md.
- **Design and decisions in separate files.** Replaces the single LOGBOOK.md. Rejected: one file per decision.
- **Easy debugging is a requirement.**
- **Light and heavy attacks only** in the first prototype. Rejected for now: directional attacks.
- **Dodge step** with invulnerability frames, cooldown and stamina cost.
- **Parry by blocking just before the hit.**
- **Swings cancel only in early wind-up**, by dodge or block.
- **Walled arena.** Ring-outs not for now.
- **Lock-on camera by default,** free camera also available.
- **Keyboard and gamepad both supported.**
- **First arena built with the starting stamina rules,** sword only. Shield comes after the fight feels right.
- **Opponent waits between attacks,** so the player has time to act.
- **Swing and dodge follow curves:** a build-up, a fast action, a soft finish. Constant speed felt off.
- **Light wind-up 0.45 s, was 0.30.** 0.30 left no time to react.
- **Opponent parries 25% of its blocks.** Before, its reaction time made every blocked light attack a parry.
- **Running out of stamina locks you out for 1 second,** for now.
- **Sword and shield added,** switchable per fighter while testing. Slower to move and attack.
- **Quality is checked three ways:** automatic checks (now with gdtoolkit lint and format), a fresh-agent review against CODING_STANDARDS.md, and playtesting.
- **Only a fresh block press parries.** Holding block gave a free parry after any action, and made a shield opponent parry most light attacks.
- **Chip damage cannot kill.**
- **Holding block drains stamina slightly** (3 per second). Replaces slow recovery while blocking.
- **The blade snaps into the hit:** a gathering swing, then a fast last stretch. A single even strike lacked punch.
- **Hit-stop on contact,** and a faster follow-through, for more weight and snap.
- **One continuous sword curve, 120 physics ticks a second, shorter hit-stop (0.04 s).** The staged swing with a 0.07 s freeze felt choppy. Replaces the separate swing and snap stages.
- **Kendo is the main inspiration,** above all for how sword hits feel.
- **The blade bounces off a guard.** It used to swing on through, which made blocks feel flat. Feel is taken from kendo and western sword fighting, without stances. Sounds from Kenney are next.
- **Sounds from Kenney** (Impact Sounds, RPG Audio; CC0), in `assets/` with renamed snake_case files.
- **Whip-like blade,** trailing then cracking forward. The stiff swing still lacked snap.
- **Stamina recovers 38 per second, was 30.**
- **Light blue gradient sky,** replacing flat grey.
- **The first sounds are rejected.** Replacements still to be chosen.
- **Octagonal arena, 20 m across,** replacing the 16 m square.
- **Opponent punishes a staggered or exhausted player,** skipping its wait.
- **Darker blue sky** fading to light, replacing the light blue.
- **Heavy strikes hit harder to the eye:** longer freeze and camera shake, for guard breaks too. No knockback, which would change spacing.
- **Fast and flowing, with longer exchanges,** rather than slow duels decided by two or three mistakes. Current numbers are not yet tuned for this.
- **First tuning for the faster pace (trial):** more health (100 to 150), shorter recoveries, stagger and freezes, cheaper attacks, and an opponent that waits less. Wind-ups unchanged.
- **Only moving while blocking costs stamina.** Standing guard is free; blocked blows still drain.
- **Two-hit light chain,** for flow. Only after contact, so missing stays punishable.
- **Riposte that can be blocked,** so a parry keeps the exchange going. The parried stagger drops from 1.0 s to 0.2 s; a guaranteed hit was rejected.
- **A blocked attack costs the attacker double,** and a block ends the chain. Over-attacking into a guard should hurt.
- **Loud riposte cue** (glowing blade, screen text, bell). A tint alone went unnoticed.
- **Riposte window is 1 s, was 0.5 s,** which was too short to react to.
- **The riposte has its own look, sound and impact,** because nobody could tell when one happened. A riposte practice mode for the opponent makes it testable from the receiving end.
- **A short delay before a parried fighter can dodge** (0.35 s). Dodging out of a riposte is good, but was available at once.
- **Sliders sit in categories that start closed, and saving is confirmed,** because one long list was hard to search and saving gave no sign.
