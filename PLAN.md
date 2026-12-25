# Plan

What to do next, in order. The design is in DESIGN.md, the reasons in DECISIONS.md.
Remove an item when it is done; git keeps the history.

## Now
- Keep tuning by playing:
  - Attack: the charged heavy, the step into a swing, the three-cut chain, the quick cut out of a dodge, punish damage.
  - Defence: block impact, escaping a stagger, the knockback when a fighter gets free.
  - Hit effects: size by weight of blow, and whether cyan reads as a hit while it also means dodging.
  - Dust: size and look; it can read as pebbles.
  - Dodge and jump per weapon: the shield's shorter dodge, and whether the jumps should differ.
  - Pace: stamina recovery that speeds up, the slower retreat.
  - Shield: whether no chip and softer hits balance out, and whether blocking needs to cost it more stamina.
  - Weapon models: whether each blade can be followed mid-swing, your own above all.
  - Fighter stand-in: whether the big head hides too much from behind, and the states still read on it.
  - Movement animations: whether the feet slide, and whether changing direction looks jumpy.
  - Resting stances and the katana's cut: whether each wind-up reads from its new start, the greatsword's low one above all, and whether the flatter katana cut reads as a cut.
  - Cuts for sword and shield and the greatsword: each still flat, to be made as that weapon would be used.
- Greatsword, keep judging by playing (the speed and shove felt about right once): in computer fights it is behind the katana (39% of rounds) and ahead of sword and shield (60%, before the shield lost its chip and some damage). Still open: the shove against a wall, how it feels to be shoved, its stamina (it ran dry often) and its own sounds.
- Play the jump and leaping attack and adjust (the flatter arc and the faster katana leap). If it stays, teach the opponent to leap.
- Contact effects: can a hit, block and parry be told apart without the words? Are the heavy ring and the release too much in a real fight, and does the ring still read as a parry?
- Sounds: can a light be told from a heavy without looking, and is dodge too much when it happens so often? Levels are under "Sound" in the tuning menu.
- Adapting opponent: does it feel like it gets wise to you, or like it suddenly becomes another fighter? If a good parrier still dominates, try a small cost for a block that missed the parry.
- Parry exchange: keep judging the escape and the held counter against the normal opponent (so far played mostly against the counter practice mode), and whether blocking a held counter is possible in practice.
- Test the gamepad controls; only keyboard has been available so far.

## Next (proposed, not yet agreed)
- Combat feel, one step at a time: COMBAT_FEEL.md. The recoil, parry and final blow contact effects and foot dust are in; still to try are a thin stroke while the blade is fast and a longer held end pose after big blows.
- Feints, to decide: are they still wanted? A cancelled swing is free now, and a charged heavy already hides its timing.
  If so, should a charge be cancellable? It is not today.
- To fix later: a missed swing stops the combo, which feels bad. Today's rule (DESIGN.md) is that a miss or a block cannot chain.

## Later (ideas)
- A debug camera: a first-person view, and one that moves anywhere, to watch either fighter from any side.
- A parry starts the parrier's stamina recovery at once, to reward standing and meeting an attack over running.
- Smooth motion on screens that are not 60 or 120 Hz (physics interpolation). Fights are already the same; only the picture may stutter.
- Opponents with different habits, then a ladder of five.
- A second human player. Split screen or shared camera is still open.
- Knockback on heavy strikes.

## Known problems
- With the camera unlocked, the angle the sword is held at sometimes looks odd.
- The sword is not always in the same place relative to the body.
- To look at: in most games your back faces the camera by default; here the view seems drawn towards a point instead.
- Watch: stamina is paid as the strike starts, so a swing cancelled early is free and feinting is cheap. If it gets spammed, try a small cost for cancelling.
- A swing stays dangerous over its whole arc while active, also where the drawn blade has already passed.
- Two hits landing together show only one burst.
- The sparks off the back of a released fighter are hard to tell from the ring.
- A block covers the whole front half, wider than the drawn blade and shield.
- Up close your own body hides most of the parry flash; the light on the ground and the sparks still show.
- Stock sounds are disliked (too thin, no weight), so the user may make their own from audio/SOUNDS.md. A loadout can replace any sound (`sounds` in its file); none does yet.
- The sounds in `assets/ai/` are temporary placeholders, the bass drop as a fighter gives out among them.
- The arena wall may hide the lower body when your back is to it (not confirmed).
- Closing the game while a mark note is open loses that mark.
- Restarting does not replay the same fight. Left on purpose for now.
