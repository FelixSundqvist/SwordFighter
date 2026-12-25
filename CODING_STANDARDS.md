# Coding standards

For the reviewer. Only judgement calls belong here; anything a machine can check goes in `tools/check.sh`.

## Structure
- A file sits in the feature folder that owns it (`fighter/`, `ai/`, `duel/` and the rest).
- Player and AI reach a fighter only through `move_dir`, `block_held`, `heavy_held` and `press()`.
- A new way for a fighter to behave is a state, not another flag checked across states.
- Anything that decides a fight runs in the physics step. `_process` only draws.
- Loadouts differ by data. No code asks which loadout resource it has.

## Code
- Reuse what exists before adding a helper. One place for each rule, derived moment and constant.
- One job per file: `duel/duel.gd` runs the duel; sound, effects and tools live in their own files.
- Keys read by polling `Input` are ignored while a text box has focus.
- Gameplay numbers come from a Resource. Cosmetic pose values may stay in code.
- No option, layer or abstraction that nothing uses yet.
- Comments give the reason the code cannot show. A known limit starts with `shortcut:`.

## Tests
- A combat or round rule has a check in `tests/`, asserting what the player would notice.
- Tests check rules and how values relate, never a tuned number: read it from the Resource, or set it in the test when the case needs a certain value.
  Tuning may then only fail a test by breaking a rule in DESIGN.md. Trying a value out needs no test change.
- A fixed bug leaves a check that fails without the fix.

## Keeping these useful
- A mistake seen twice becomes a check in `tools/check.sh` if a machine can judge it, else a line here.
- Delete lines that no longer match the code.
