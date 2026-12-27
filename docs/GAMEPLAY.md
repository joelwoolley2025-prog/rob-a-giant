# Gameplay: knock him down, then rob him

Written 2026-12-27, after the producer's second "not fun": *"climbing an almost permanently sleeping giant to steal invaluable coins is not fun. overhaul the gameplay but ROUGHLY keep the theme. but the music and graphics are great."* This replaces the core loop in [GDD.md](GDD.md). Theme, look, music, race, jobs, nightly twists and Dream Dash stay.

## What was wrong, and the answer to each

| Problem | Answer |
|---|---|
| He sleeps for 4 minutes out of 5 | He is **awake and hunting you**. He only lies down when you knock him down |
| Climbing is slow and always the same | One verb does everything: **BONK**. You lock on, fly at the target, hit it and bounce off towards the next. Toe to nose in eight bonks |
| Waiting for the snore to pry | Treasure is **bonked loose**. No waiting for a beat |
| Coins don't matter | Every treasure has a **power** you can wear, and coins buy bigger **bonkers** that crack richer treasure |
| Nothing to lose, nothing to chase | You carry a **stack** on your head. Bigger stacks pay more, and one hit scatters the lot |

## The loop (about 90 seconds)

1. **FIGHT.** He walks, stomps, slams, throws and leaps. Dodge, and bonk his glowing sore spots to fill the DIZZY bar. Every bonk pays coins; a chain (no more than about 3 seconds between bonks) multiplies them. The nose is the jackpot.
2. **KNOCKOUT.** Full bar: he wobbles and crashes onto his bum. Treasure bursts out of him.
3. **ROB HIM.** About 28 seconds. Bonk treasure off his body, stack it on your head, glide home. The last 5 seconds he stirs.
4. **RUN.** He gets up **angrier** (rage 1 to 5: faster, more attacks, better treasure) and goes for whoever has the tallest stack. Banking while he is up pays double.

A **night** ends after the fifth knockout, or at the first knockout after 7 minutes. Then: podium, new twist, new jobs, rage back to 1.

## Verbs

| Verb | PC | Pad | Notes |
|---|---|---|---|
| Bonk | Click or F | R2 or Y | Homes in on the marked target. In the air it reaches much further. Pressing as the ring closes is PERFECT: double damage and a higher bounce |
| Dodge | Q or Shift | B | Short dash, nothing can hit you during it |
| Jump, glide, climb | as before | | Climbing walls still works, it just isn't the main road |
| Use | E | X | Stall, portal, drop your stack |

Bouncy mushrooms round the lawn throw you to belt height.

## His moves

All client-judged, like before: the server says what and when, each player's own game decides whether they were hit. A hit scatters your stack and floors you for a second. There is no trip back to camp.

| Move | From rage | Counter |
|---|---|---|
| Walk | 1 | Don't stand where the ring is |
| Stomp | 1 | Jump the shockwave |
| Slam | 1 | Dodge the circle. His fist then **sticks** for 3 seconds: free bonks, and a road up his arm |
| Boulders | 1 | Get out of the ring, then **bonk the boulder back at his face** |
| Shake | 1 | He does it when somebody has stood on him too long. Hold a wall, or jump off |
| Swat | 1 | For anyone bouncing on him. His hand goes red, then comes right across: dodge through it, or be somewhere else |
| Leap | 3 | Get out of the big circle, jump the wave. He is winded for 2 seconds |

## How it is built

- `GiantCycle` publishes one attribute: phase, stage, and the current and previous **act**. An act is a kind, a start time, a length, a place to start and a place to end.
- `GiantActs` turns (act, time) into a pose, so every client and the server agree without replicating parts. Any act can interrupt any other: the pose cross-fades from the one before it.
- `GiantBrain` (server) picks acts, owns the dizzy bar, the stage and the night.
- The dizzy bar measures **skill, not power**: a new player and a veteran fill it equally fast. Power decides coins and which treasure you can crack. So friends of any level can play together.
- Treasure has toughness instead of a level lock. Anyone may try to crack anything, and everybody's bonks add up.
