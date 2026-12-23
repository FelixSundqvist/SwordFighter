# Plan

What to do next, in order. The design is in DESIGN.md, the reasons in DECISIONS.md.
Remove an item when it is done; git keeps the history.

## Now
- Keep tuning by playing: block impact, escaping a stagger, the three-cut chain, the quick cut out of a dodge and punish damage. The dodge-based ones have not been tried yet.
- Play the jump and leaping attack and adjust. If it stays, teach the opponent to leap.
- On hold: play the parry exchange against the normal opponent and adjust: the lock, the escape dodge, held ripostes and the chase. The first playtest showed no held riposte and no chase.
- Test the gamepad controls; only keyboard has been available so far.

## Next (proposed, not yet agreed)
- Combat feel, one step at a time: COMBAT_FEEL.md. The recoil, parry and final blow are in; next are contact effects for hits.
1. Feints: make cancelling a heavy wind-up worth doing.

## Later (ideas)
- Chargeable heavy attack: hold to charge, release to strike. Being hit while charging breaks the charge. It is the answer to constant blocking: the longer the charge, the more stamina it drains from a blocker, and a full charge breaks the guard. Today a blocked heavy costs the attacker more (48) than the blocker (40). It needs a reason and a strategy to use it; today it has no clear purpose. Fits with feints (above).
- Exhaustion keeps counting down while staggered. Now each hit prolongs it, so running out of stamina can mean several hits in a row with no way to act.
- Smooth motion on screens that are not 60 or 120 Hz (physics interpolation). Fights are already the same; only the picture may stutter.
- Claymore loadout, and more damage for sword only (both agreed in DESIGN.md).
- Opponents with different habits, then a ladder of five.
- A second human player. Split screen or shared camera is still open.
- Knockback on heavy strikes.

## Known problems
- A swing stays dangerous over its whole arc while active, also where the drawn blade has already passed.
- A block covers the whole front half, wider than the drawn blade and shield.
- Up close your own body hides most of the parry flash; the light on the ground and the sparks still show.
- Final blow: the freeze right before the loser flies away feels slightly awkward. To try: a shorter freeze (`final_hit_stop`), or let the loser start moving slowly during it.
- Sounds are disliked; CC0 sword recordings still to be chosen.
- The arena wall may hide the lower body when your back is to it (not confirmed).
- Restarting does not replay the same fight. Left on purpose for now.
