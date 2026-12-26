# Design

Melee duel game prototype (working title: none yet). The game we want; edit in place. Lines marked `(not built)` are agreed but missing; everything else, outside Proposed and Open, is how the game should behave now. Exact tunable numbers live in the resource files.

## Goal
- Melee weapon fighting game that feels like a real duel.
- Pace: fast and flowing, with longer exchanges. Accessible, with a skill ceiling.
- Main inspiration: kendo, above all for how sword hits feel.
- Third-person camera.
- Single player against AI.
- 2-4 player multiplayer. (not built)
- Target: Mac.
- Target: PC. (not built)
- Target: consoles, later. (not built)

## Rules of play
- A duel goes to the first fighter with 2 round wins.
- Simple stamina system. Over-attacking has a cost and leaves openings that a defensive player can use.
- Blocking without a shield takes minor chip damage, which never kills. A shield block takes none.
- Backing away from the opponent is slower than walking towards or around them, so a runner can be caught.
- A swing steps forward towards an opponent out of arm's length, once it can no longer be cancelled. Up close nothing moves.
- Loadouts: each weapon setup is a style with its own strengths and weaknesses, in speed, strength (damage) and defence.
  - Katana (a single blade, no shield): more agile and offensive, stricter parry and defense timing, more chip damage when defending.
  - Sword and shield: the balanced one. Slower movement and attacks, softer hits, a shorter and slower dodge, no chip damage, a more forgiving parry.
  - Health, stamina and its recovery, and the dodge and jump numbers belong to the loadout, so each weapon can differ.
  - The katana is the glass cannon: it also hits harder than sword and shield.
  - Greatsword: high strength, middling defence, lower speed, more reach and a wider swing. It is drawn with a thicker, longer blade and a wider swing, and its light chain has two cuts. Its hits and blocked swings shove the other back, which is how it keeps its distance; a parry or a dodge takes no shove.

## Combat, first prototype
- Attacks: light and heavy only, no directional aiming.
- Charged heavy: holding the heavy button stops the swing drawn right back, and letting go strikes. It hides the moment of the blow.
  - Damage grows with the time held and is at its most well before the strike is let go by itself, so holding on is a bluff.
  - A blocker loses more stamina the longer the charge, and a full charge takes all of it, which breaks the guard. It can still be parried or dodged.
  - While holding you can only creep, in any direction. You cannot dodge or block, and being hit breaks the charge.
  - A blade that heats and swells, a ring and sparks at full, the state word and a bar for your own show how far it is.
  - The opponent charges too, and tries to dodge a full charge it would otherwise block.
  - The more of its recent blows you parry, the more often the normal opponent swings heavy and holds it back, so the moment cannot be counted from the start of the swing.
- Chain: a light press during a light swing or riposte that is not stopped (a hit, a guard break or a miss) follows with a quicker cut, alternating sides. Three swings at most, two with the greatsword; a block cannot chain. Only a miss at the end of a chain pays the longer recovery. The later swings are quicker than a normal light attack on purpose. After a hit, there is only a tiny moment to dodge or raise a fresh block before the next cut; a guard already held comes up by itself.
- Quick cut: a light press at the end of a dodge, or just after it, has a shorter wind-up, to meet an opponent that steps in. Not after the dodge out of a parry.
- Punish: a hit on someone recovering from a swing or exhausted does more damage and lands harder. A leap against an open target has its own bigger damage instead.
- A hit in the back half of the target does more damage, the same amount for every attack. It is not added to a punish or an open leap.
- Jump: costs stamina, dodges nothing and cannot be steered. You cannot block or dodge until you have landed. On its own it is only a risk.
- Leaping attack: press jump and attack together, or attack early in a jump, to dive forward with an overhead cut, like fumikomi in kendo. High risk, high reward: it always hurts more than a light attack, and does great damage if the target is open when it lands (in its own swing or recovery, in the air, staggered or exhausted). It can be blocked, parried or sidestepped. It flies flatter than a jump; how evenly it moves forward is set per loadout. It cannot be cancelled, and unless it lands clean its long recovery leaves you open, longest if it hits nothing. A clean hit recovers very quickly, as the reward.
- Breaking a guard with a leap counts as a clean hit. A riposte or the second swing of a chain cannot turn into a leap.
- A leap ends in a low crouch, then the fighter stands up.
- The opponent punishes a failed leap, if it is close enough. Once it has seen you jump, it does not swing until you have landed, so a jump without an attack is not punished in the air. It does not swing into a leap it has seen either.
- The opponent leaps itself, from outside arm's length and not into a swing that is still coming, sooner when you cannot answer. A practice mode only leaps, to practise against it.
- A dodge flows into a jump or leap once its invulnerability is over.
- Dodge: a step with invulnerability frames; costs stamina and has a cooldown.
- Parry: press block just before the hit lands. The window is tight, so a parry feels earned.
- Riposte: a light press shortly after a parry counters with a quicker cut. It cannot be parried. One held back a moment lunges further, to catch an early dodge.
- Being parried locks you: no walking, attacking or blocking. The only early way out is a dodge, as far as a normal one but dearer in stamina, so the one who parried keeps an edge even if you escape. Dodging at once beats a prompt riposte, a slightly later riposte catches that dodge, and a riposte that waits too long can be blocked.
- An opponent that passes on its riposte can still attack with a heavy.
- The opponent sometimes holds its riposte back to catch an early dodge, presses on if you escape, and tries to dodge out of your parries. It guesses; it does not react to your dodge faster than you could.
- While a riposte is ready the blade glows gold. For your own, the screen also says so with a shrinking bar. A bell rings for either side's parry, lower when you are the one parried. Running out of stamina cancels it. The counter itself keeps the glow, is named on screen, has its own swing and contact sounds, and on contact, blocked or not, gets the longest freeze but for the final blow, and the strongest shake. A fully charged heavy that lands or is blocked matches both.
- Commitment: a swing can be cancelled only during early wind-up, by dodging or blocking.
- A block only covers attacks from the front.
- Arena: octagonal, 20 m across, walled, no ring-outs.
- Camera: locked on the opponent by default, can switch to free. With the free camera your fighter faces where it moves, not the opponent.
- Controls: keyboard and mouse, and gamepad. Space jumps, Shift dodges, right click or L blocks, E or K is the heavy attack.

## Constraints
- Speed and other game values must be easy to change, in real time.
- The game must be easy to debug.
- A fight plays the same at any frame rate. The rules run on a fixed step, the same for every player; only drawing follows the screen.

## Pacing and motion
- The opponent holds back between attacks, so the player has time to act.
- It does not hold back when you are staggered or exhausted: it closes in and punishes.
- Light attacks must be slow enough to react to.
- The opponent parries only some of the attacks it blocks.
- Swings and dodges are not constant speed: build-up, fast action, soft finish. The curves are tunable.
- The blade whips: it trails behind the hand, then cracks forward into the hit.
- Gradient sky, dark blue above to light at the horizon.
- A sword attack reads as wind-up, swing, then a snap right before the hit. The blade is fastest just after it.
- A blade that meets a guard bounces back, further on a parry.
- Sound: a swoosh per swing, and distinct sounds for a hit, block, parry and guard break.
- Swing and contact sounds grow louder and deeper with the weight of the blow, repeats vary, and all are heard with a trace of one echo. What each sound should be: audio/SOUNDS.md.
- (not built) Contact sounds have real weight, and differ by weapon and shield.
- A landed, blocked or parried blow freezes both fighters briefly (hit-stop).
- A hit that lands bursts in flash and sparks of its own colour, seen through the body in front of it. Heavier blows burst bigger; a counter (gold), a full charge and the final blow are biggest, and the final one lingers. A block and a guard break puff are seen through the body too; a guard break is at full size.
- The shape of the sparks tells the outcome too: a hit sprays onward, a block or guard break stays a short puff at the guard, and a parry or a heavy strike that lands opens a ring facing the camera.
- Dust rises off the floor where weight comes down: most on a leap landing and the loser's fall, less on a jump landing and a heavy step. It also rises as a fighter gives out. A light swing raises none.
- A block is felt, but less than a parry: a freeze, a small shake, the guard jolted back, and a small orange flash with sparks.
- Heavy strikes and guard breaks freeze longer and shake the camera. A heavy strike that lands freezes and knocks off balance a step below a parry.
- A parry has its own longer freeze and a small shake. The blades flash and spark where they meet, and the attacker is thrown off balance further than by any hit (only drawn).
- The blow that ends a round freezes longest. The winner holds still while the loser gathers speed, flies back and lands on the ground, in one motion.
- A struck fighter is visibly knocked off balance, further by heavy strikes, counters and guard breaks. Only drawn: it never changes distance.
- A hit that takes a fighter out of exhaustion, a parry or a guard break does knock them back, with a purple burst and a longer freeze. The burst is a large ring seen through the bodies, and the one released flashes white, sprays sparks off the back and raises dust.
- Each weapon and the shield is a simple model in flat colours that shows what kind it is: a curved single-edged katana, a straight sword with a crossguard, a long-gripped greatsword with a wide guard, and a curved pointed shield. The blades are drawn thick and pale so they can be followed.
- Each fighter is a small, big-headed mannequin in one plain colour. It is a placeholder from a free pack. It breathes while standing, and runs, walks backwards or strafes by how it moves, holding still in a freeze. A dodge hops the way it goes and a blow on the body flinches, a parry, guard break or release reeling further; both clips are stretched to our timings, and the game alone moves the fighter. The head stays level through all of it, until the fighter falls.
- A light cut moves the body too, from the pack's clip, timed to the swing and turned for the way it cuts.
- Heavy and leaping attacks, jumps, exhaustion and the fall move the body too, from the pack's clips, timed to our states; the game alone moves the fighter. In a leap the hands rise with the blade, up the middle, and are back by the blow.
- The fighters hold their weapons: their arms follow the sword and shield, with both hands on the katana and greatsword. A fallen fighter lets go. The arms never change where a blade goes.
- Resting: each style in its own pose, one a person would hold that weapon in. The katana on the right, hands low, blade out where it is seen past the body; the greatsword trailing behind and out to the right, hands by the hip, the tip just off the ground; sword and shield with the sword forward by the right hip and the shield before the left shoulder. The resting pose is only drawn: the sword is back on its line by the hit.
- The edge leads: a blade rests edge down, turns in the wind-up so that each sideways cut goes edge first, and comes down edge first in a leap. Only drawn.
- Swings are right-handed: the first cut goes right to left, and each cut in a chain comes back the other way.
- The katana's light cut is slightly slanted and wide: drawn back a little raised, level at the hit, ending low on the far side. Sword and shield cut a short slant beside the shield. The greatsword cuts horizontally, coming round out of its trailing rest.
- Play comes before realism: the blade stays in view from the player's camera.
- What is drawn matches the rules: the blade reaches as far as a hit does, a guard lies across the body, a helpless fighter lets the sword drop, and the shield moves and falls with the body.

## How states are communicated
A state the other player has to react to shows in more than one way, never by colour alone. The ways are pose and blade, particle effects (sparks, rings, dust), flashes, freeze and camera shake, and sound. A new state, or a change to how one is shown, updates its row here. The word and colour stand in for real animations.

| State or event | Colour (word) | Body and blade | Effects | Sound |
|---|---|---|---|---|
| Light, heavy wind-up | yellow, orange | blade drawn back, further for heavy | dust from a heavy step | swoosh just before the hit, fuller for heavy |
| Charging, full charge | light to deep blue | blade heats, swells, flickers when full | glow; ring and sparks when full; bar for your own | chime when full |
| Leap | orange red | dives with the blade overhead | dust on landing | heavy swoosh |
| Recovering from a swing | purple | blade carried through | | |
| Block | light grey | guard across the body or shield in front | | |
| Blocked | | guard jolts back | orange puff and flash, freeze, small shake | metal |
| Parry | white, then magenta on the parried | parried blade knocked away, body thrown | ring, freeze, shake | metal and bell, lower when you are parried |
| Counter ready, counter | gold | thick glowing blade | bar and screen text for your own | own swing and hit sounds |
| Dodge | cyan | hops the way it dodges, sword kept in hand | | short whoosh |
| Jump | purple | leaves the ground | dust on landing | rising whoosh |
| Light, heavy hit | | knocked off balance, further for heavy | spray for light, ring for heavy; freeze, shake for heavy | punch |
| Staggered | magenta | sword drops | | dull thud, under the blow that caused it |
| Guard break | magenta | knocked off balance | puff, freeze, shake | plate |
| Exhausted | dark purple | bent over, sword tip down, heaving | dust as they give out | a quick bass drop on entering, lower for your own |
| Released | purple burst | flashes white, knocked back | large ring, sparks off the back, dust, longer freeze | its own burst of air and low thump |
| Defeated | grey | thrown and lands | dust, longest freeze | the hit's own |

## Stamina, starting rules (implemented, to be tuned by playing)
- Attacks cost stamina; heavy attacks cost more. It is paid as the strike starts, so a swing cut off before that costs nothing.
- The stamina bar slides down when stamina is spent instead of jumping.
- A missed or blocked attack has a longer recovery (the opening).
- Blocking a light hit costs less than attacking. A parry costs nothing and staggers the attacker.
- Stamina returns after a short delay while idle, staggered or exhausted, slowly at first and then faster, so backing off properly pays. Spending starts the curve again. Blocking while still is free; moving while blocking drains it very slightly, and running out this way exhausts.
- An exhausted fighter is bent over with the sword tip down, and heaves with each breath until it is over.
- Running out of stamina: the current action finishes, then nothing works for a moment. A clean hit ends it, so it is punished only once, and stamina starts to return at once. A hit before then, while that last action is still going, is not a punish for exhaustion and does not end it.
- A block that loses its last stamina breaks instead (stagger, no extra exhaustion).
- A blocked attack costs the attacker the same stamina again, unless it breaks the guard.
- Against turtling: heavy attacks drain a lot of stamina from a blocker.
- Only a fresh press of block can parry. Holding it through an attack or dodge does not, and tapping repeatedly does not re-arm it.

## Debug tools (debug builds only)
Until there are real animations, each fighter shows its state as a floating word, and what a blow did pops up over the one it reached. The body takes the colour of the state, in every build: yellow to red for an attack, white, grey and cyan for protected, purple and pink for open, gold for a counter.
Keys 1 overlay, 2 hitboxes, 3 tuning sliders and colour pickers (a base that every loadout follows for each value it does not set itself; in categories that open on click, or from a start option; a message confirms saving; a changed value is highlighted and can be reset to the saved one, and a number can be typed), 4 opponent mode (normal, idle, attack only, block only, riposte: never attacks first, parries and counters, exhausted and guard broken: held that way until hit, chain, heavy only, avoidant: keeps away and dodges, leap: only leaps, backing off for the distance), 5 your loadout, 6 opponent loadout, 7 no dying (both stop at 1 health, for practice; also the `--nodie` start option), P pause, I step, O slow motion, M stops the fight and takes a note on what felt wrong, saved with the moment to `build/marks.txt`, N does the same for a note of your own, also while tuning, saved to `build/notes.txt` and not something to act on, C steps through looking views (free flight, around you, around the opponent, your eyes, back to the game camera), H hides your body in them, and F parks the free camera so that you can fight while it watches. State changes, hits and the opponent mode (each round and when changed) are printed to the output log, in every build.

- (not built) Testing tools and practice modes, start options included, are left out of the released game; only modes we choose to keep are in it.

## Proposed, not decided
- Each weapon style has its own way of making space: the katana by dodging, mostly backwards; sword and shield by blocking, mostly while moving forwards; the greatsword by shoving the other away. Only the greatsword's shove is built as something of its own.
- Start as 1v1.

## Open
- Which other weapons to add. Each is a slight variation on one of the styles under Loadouts.
- Whether local multiplayer uses split screen or a shared camera.
- Online multiplayer: later, if at all.
