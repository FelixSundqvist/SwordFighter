# Coding standards

For the reviewer. Only judgement calls belong here; anything a machine can check goes in `tools/check.sh`.

## Structure
- A file sits in the feature folder that owns it (see AGENTS.md).
- Player and AI reach a fighter only through `move_dir`, `block_held`, `heavy_held` and `press()`.
- A new way for a fighter to behave is a state, not another flag checked across states.
- Anything that decides a fight runs in the physics step. `_process` only draws.
- Loadouts differ by data. No code asks which loadout resource it has.

## Code
- Reuse what exists before adding a helper. One place for each rule.
- Gameplay numbers come from a Resource. Cosmetic pose values may stay in code.
- No option, layer or abstraction that nothing uses yet.
- Comments give the reason the code cannot show. A known limit starts with `shortcut:`.

## Tests
- A combat or round rule has a check in `tests/`, asserting what the player would notice.
- A fixed bug leaves a check that fails without the fix.

## Keeping these useful
- A mistake seen twice becomes a check in `tools/check.sh` if a machine can judge it, else a line here.
- Delete lines that no longer match the code.
