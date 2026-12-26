# Progress

Re-read this and [GDD.md](GDD.md) after any context compaction. Current milestone: **M1 built, waiting for the producer's 10-minute playtest.** Do not start M2 before the answers are in.

## Done

### M0: Setup and originality check (2026-12-26)

- Studio MCP connected to the open place, which held only a baseplate and a spawn point.
- Git for Windows installed; repository created with `main` as the branch. Local only, no remote.
- Script Sync live on three folders (see Setup below).
- Title and concept searched on Roblox. Results are in [PLAN.md](PLAN.md).
- Producer approved the sharper twist: "Wake it on purpose".

**Tested**

| Check | Result |
|---|---|
| Edit on disk reaches Studio | Pass, 0.6 s, byte sizes match |
| Script made in Studio reaches disk | Pass, 0.3 s |
| Delete on disk removes it in Studio | Pass, 0.5 s |
| Module, server and client scripts get the right type | Pass |
| Synced server and client scripts run in a solo playtest | Pass |
| Scripted test with 2 clients | Pass, both joined in 7.2 s, 16.3 s in total |

**Not tested:** sync resuming after Studio restarts, simulated lag, phone layout. There is no game yet to test them on.

### M1: Grey-box fun test (built 2026-12-26)

One moving giant (Mossback) in plain parts: ride, climb, pry on the snore, carry alone, with friends or with the goblin, HEAVE, glide, bank, noise, stirring, wake, stomps, deliberate wake by nose hair, Crown Jewel, one upgrade (Strength).

**Risk 1, riding a moving giant.** Three clients, about 136 ms ping with jitter and loss.

| Approach | Own position | How others see you | Verdict |
|---|---|---|---|
| A: physics-driven limbs | One player drifted 26 studs and fell | Up to 15 studs off | Rejected |
| B0: apply the bone's motion locally | Steady | Up to 69-106 studs off (p95) | Rejected |
| B1: B0, plus sending your place on the bone | Steady, nobody fell | Idle 0.0-0.13 off, walking about 2.8 behind | **Chosen** |
| C: Server Authority | Not tested | Not tested | Needs a place setting changed; ask first |

Walking players appear about 2.8 studs behind, outside the 1.5 mark in PLAN.md. That looks like plain network delay.

**Risk 2, carrying together.** Same lag, median of repeated starts.

| Approach | Input to movement | When the leader quits |
|---|---|---|
| L: the lead carrier's own game moves it | 34 ms | Moving again in 0.11-0.14 s, 7.6-stud jump, blended over 0.35 s |
| S: the server moves it | 219 ms | 0.37 s, about 1-stud jump |

**L chosen**, because the brief wants a response within 100 ms.

**Game checks**

| Check | Result |
|---|---|
| First minute with real keys: pry, jump, glide, bank | Pass, banked 12 s after getting control |
| Climb from the ground to the crown with real keys | Pass, 19 s, one rest on the shoulder |
| Nose-hair wake, sneeze launch, glide to camp | Pass |
| Noise wake from bad pries and drops | Pass |
| Stomp knockdown, back at camp in 3 s | Pass |
| Giant settles in the second pose with fresh loot | Pass |
| Crown Jewel: pry while awake, bank at double pay | Pass, 8,000 coins |
| Strength: buy twice, refused when short of coins | Pass |
| Solo bot, 85 s with a wake | Pass, 4 banks, 0 errors, 54 FPS |
| Crew of 3 with lag, leader quits mid-haul, wake | Pass twice with the fling fix in, 5 banks each, 0 errors |
| Phone layout, iPhone 13 and Galaxy A06 simulated | Pass, no overlaps |
| Console | Only the two old messages listed under Known issues |

**Not tested:** real phones and their frame rate, gamepad, more than 3 players, two real people talking to each other, the wake on the 5-minute timer, the "CLOSE!" near miss, how stirring looks.
## Next

1. Producer's 10-minute playtest and five answers.
2. Fix what the playtest finds in grey. If it isn't fun, change the loop before any art.
3. M2: Hand, Boot and Pocket at final quality, with the full first three minutes.

## Known issues

- **A crew was once flung about 190,000 studs away.** Seen in 1 of the 5 lagged crew runs before the fix, as a helper joined a haul while the giant was awake. The cause is not proven. Players no longer collide with each other, speed is capped, and anyone past 1,500 studs goes back to camp. The cap has not fired since (2 runs). The lab bot keeps a flight recorder in case it returns.
- **Helpers can't steer.** Only the lead carrier chooses the direction.
- **Other players don't see your glider**, and they see loot over your head while you climb, not on your back.
- **No sliding or rolling on loot yet**, and no climb, carry, strain or glide animations. No pings or emotes. All are M2 or M3.
- **The server trusts where a rider says they are.** It checks reach from that place, but not speed. Needs hardening by M5.
- **The Crown Jewel is easy to glide home** (9 s, solo). Balance after the playtest.
- **Big avatar accessories can fill the camera** at spawn.
- **Coins and strength reset every session.** Saves are M4.
- **Console noise that isn't ours.** An empty playtest already logs a `HttpRequestsCache` data store access message and an asset-type error for `203785492`. The place had no other scripts, so the source is outside our code and not yet traced. Any *other* message counts as a failure.
- **Studio can't use data stores yet.** "Studio access to APIs" is off for this experience. Saves need it in M4, and it is an experience setting, so the producer turns it on.
- **Scripted tests stop at 8 clients.** The 12-player target needs real players on a private server.
- **Title clash.** "Rob A Giant" and "Rob the Giant" already exist, both tiny. Revisit at M6.

## Decisions

| Date | Decision | Why |
|---|---|---|
| 2026-12-26 | Twist: crews can wake the giant on purpose | Producer's choice. Every close rival sells "don't wake it". |
| 2026-12-26 | Script Sync, not Rojo | Built into Studio, nothing extra to install, passed every test. Models and parts are not in Git, so world-building code must be able to rebuild them. |
| 2026-12-26 | Client scripts live in `ReplicatedStorage.Client` | A client-context script under StarterPlayerScripts would run twice. |
| 2026-12-26 | Decide on Server Authority inside M1, not before | It affects movement, carrying and anti-cheat together, so it is compared as rider approach C instead of assumed. |
| 2026-12-26 | Poses must target AnimationConstraint joints, not Motor6D | Playtest characters already spawn with 15 AnimationConstraints and no Motor6Ds, and Roblox makes this mandatory for R15 on 2027-02-18. |
| 2026-12-26 | Keep our "Dream" events clear of "Dream Night" and "Dream Egg" | "Climb the Sleeping Giant" already uses those names. |
| 2026-12-26 | Riding uses B1, carrying uses L | Best measured results; tables above. |
| 2026-12-26 | The snore is the clock for everything: pries on each snore, HEAVE and hair pulls on each half beat | One rhythm to learn. The server re-checks the timing. |
| 2026-12-26 | Sprint cut from M1 | Gliding and HEAVE already cover speed. Revisit after the playtest. |
| 2026-12-26 | The glider opens by itself until your first bank | New players jumped, splatted and lost the coin. |
| 2026-12-26 | Players pass through each other | Bumping dragged shared hauls and would let people shove friends off ledges. |
| 2026-12-26 | After slipping off you need half your grip back before climbing | Without it you hop at the wall and get nowhere. |

## Setup

- Project folder: `C:\Users\joelw\Documents\RobAGiant`. Disk is the source of truth for code.
- Sync map: `src/Shared` to `ReplicatedStorage.Shared`, `src/Client` to `ReplicatedStorage.Client`, `src/Server` to `ServerScriptService.Server`.
- File names set the script type: `Name.luau` is a module, `Name.server.luau` a server script, `Name.client.luau` a client script.
- To set sync up again: select the three folders in the Explorer, right-click, Script Sync, Sync to, and choose `src` itself. Studio adds a subfolder per instance, so choosing `src/Shared` nests it twice. If asked, keep the **Disk version**.
- Multi-client tests: call `StudioTestService:ExecuteMultiplayerTestAsync(players, args)` through the Studio MCP. A server script reads `GetTestArgs()` and finishes with `EndTest(result)`.
