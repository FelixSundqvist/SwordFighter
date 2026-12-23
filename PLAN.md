# Plan

What to do next, in order. The design is in DESIGN.md, the reasons in DECISIONS.md.
Remove an item when it is done; git keeps the history.

## Now
- Play the riposte and adjust.

## Next (proposed, not yet agreed)
1. Feints: make cancelling a heavy wind-up worth doing.

## Later (ideas)
- Opponents with different habits, then a ladder of five.
- A second human player. Split screen or shared camera is still open.
- Knockback on heavy strikes.

## Known problems
- Sounds are disliked; CC0 sword recordings still to be chosen.
- Most of the added sound files are unused.
- The sound code is skipped in tests, so a renamed player is not caught.
- The swoosh timing is a constant in `duel/duel.gd`, not in tuning.
- The arena wall may hide the lower body when your back is to it (not confirmed).
- Restarting does not replay the same fight. Left on purpose for now.
