# Progress

Re-read this and [GDD.md](GDD.md) after any context compaction. Current milestone: **M2, levels and loot pass**. It lives on `main` at github.com/joelwoolley2025-prog/rob-a-giant. It is written, but **not yet played through in Studio**.

**M1 playtest verdict (2026-12-26): "It wasn't fun yet."** The producer did not say why, and then set the current direction: "focus primarily on looks, gui, sounds, ect. go for the same gui and game feel as steal an egg". So the core loop has not been changed or proven fun. Ask again once the new look has been played.

## Done

### M0: Setup and originality check (2026-12-26)

- Studio MCP connected to the open place, which held only a baseplate and a spawn point.
- Git for Windows installed; repository created with `main` as the branch. On GitHub since 2026-12-26.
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

**Not tested in M1:** real phones and their frame rate, gamepad, more than 3 players, two real people talking to each other, the wake on the 5-minute timer.

### Look, GUI and sound pass (built 2026-12-26)

Reference: "Steal an Egg". We take its energy (fat outlined lettering, glossy chunky buttons, saturated colour, numbers flying everywhere), not its layouts, art or assets, because the brief forbids copying.

- **Giant:** dressed as Old Mossback, with a beard forest, crown, striped shirt, patched boots, a snot bubble that swells on the beat, eyes that peek while stirring and glare while awake.
- **World:** checkered island, camp with tent, stall, lanterns and stepped plinths, open sea, sleeping giants on the horizon, light that shifts with the sleep state.
- **Treasure:** 14 kinds on our own generated meshes, with rarity labels and glows. A goblin that follows you.
- **GUI:** sleep meter with the giant's face, coin purse, Upgrades, Treasure Book and Settings windows, prompt rings on the loot, popups, toasts, flying coins.
- **Sound:** 20 effects, a snore, calm and wake music, separate music and effects volume.
- **Upgrades:** Strength, Sticky Gloves, Quiet Boots, Silk Glider. Banked treasure earns a little every second.

| Check (the bot runs came before the last change, which only moved the idle goblin) | Result |
|---|---|
| Solo bot, 100 s with a wake | Pass, 6 banks, 0 errors, 57 FPS on the producer's PC |
| Crew of 3 with lag, leader quits, wake | Pass, 4 banks, 0 errors, 0 flings, 55 FPS |
| Nose hair, sneeze, launch, wake | Pass, played through by script |
| Near miss "CLOSE!", stirring look | Pass, looked at |
| Buy an upgrade by tap on a simulated Galaxy A06 | Pass |
| Windows on simulated Galaxy A06 (Upgrades) and iPhone 13 (Treasure Book) | Pass, inside the safe area |
| Settings: both volumes and both toggles clicked | Pass, the sound levels changed |
| Glide out to sea with no input | Pass, turned back and landed on the beach |
| Console | Only the two old messages under Known issues |

**Not tested:** how anything *sounds* (sounds load and play, but Claude cannot hear them), real phones and their frame rate, gamepad, more than 3 players, the 5-minute timer wake, whether reduced shake and flashing feel reduced enough, the Settings window at phone size, the Crown Jewel being robbed with the new look.

### Levels, loot and boosts pass (written 2026-12-26)

The producer's seven requests, and where each one is:

| Request | What was built |
|---|---|
| Softer snore | A low, filtered purr that swells and fades, with its own volume in Settings |
| Progression and a goal | Levels and XP, saved between visits; the next goal is always on screen; The Climb window shows the whole road to the Crown Jewel |
| Parts that need a higher level | Boots 3, Belt 6, Pockets 10, Beard 15, Ears 20, Crown 25, Jewel 30. The server refuses the loot; the climber's own game refuses the climb |
| More loot | 34 treasures plus pocket change, with Golden, Dreaming and Cursed versions |
| Small Robux boosts | Four 10-minute boosts and a 15-minute bundle, with receipts saved. **Not on sale until product ids go into `Boosts.luau`** |
| Harder to steal | Tighter timing for rarer loot, bad pulls slip back, louder mistakes, faster grip loss, fleas that chase you |
| Depth and saturation | Stronger colour and contrast, darker violet shadows, thinner haze, richer grass and sea; layered windows |

Checked outside Studio on 2026-12-26, by running the shared modules on their own and type-checking everything:

| Check | Result |
|---|---|
| All 31 loot spots land on a part of their own zone | Pass |
| Every treasure has a mesh | Pass |
| Hauls needed to open each part, on average odds | 5, 10, 16, 26, 41, 61; level 30 after 78 |
| Solo bot stuck in open grass, once each side | Reproduced: it dithered at X = 78 with a heavy piece, touching nothing. The bot's steering is fixed; players were never affected |

**Not tested:** the last colour values (nobody has looked at them), how the new snore sounds, the full loop after these changes, a real purchase, real saves, phones.

## Next

1. Run the solo bot at level 1 and level 25, then a crew of 3, and look at the new colours in all three sleep states.
2. Producer creates the five developer products and plays from a fresh start.
3. Act on that. If the loop is the problem, change the loop before adding content.
4. Finish M2: the full first three minutes, proper climb, carry and glide animations, pings and emotes.

## Known issues

- **A crew was once flung about 190,000 studs away.** Seen in 1 of the 5 lagged crew runs before the fix, as a helper joined a haul while the giant was awake. The cause is not proven. Players no longer collide with each other, speed is capped, and anyone past 1,500 studs goes back to camp. The cap has not fired since (2 runs). The lab bot keeps a flight recorder in case it returns.
- **Helpers can't steer.** Only the lead carrier chooses the direction.
- **Other players don't see your glider**, and they see loot over your head while you climb, not on your back.
- **No sliding or rolling on loot yet.** Climb, carry and glide are simple code-driven arm poses, not finished animations. No pings or emotes. All are M2 or M3.
- **No true hit-stop or slow motion.** Roblox can't slow time, so a pry kicks the camera and a near miss drains the colour.
- **Poses are hard to judge under the producer's avatar bundle**, which hides most of the body. Check on a plain R15 character.
- **Material generation fails every time**, so surfaces use Roblox's built-in materials. The goblin mesh was refused by moderation, so it is built from parts.
- **The server trusts where a rider says they are.** It checks reach from that place, but not speed. Needs hardening by M5.
- **The Crown Jewel is easy to glide home** (9 s, solo). Balance after the playtest.
- **Big avatar accessories can fill the camera** at spawn.
- **Console noise that isn't ours.** An empty playtest already logs a `HttpRequestsCache` data store access message and an asset-type error for `203785492`. The place had no other scripts, so the source is outside our code and not yet traced. Any *other* message counts as a failure.
- **Studio can't use data stores yet.** "Studio access to APIs" is off for this experience. Until then Studio playtests start from nothing. It is an experience setting, so the producer turns it on.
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
| 2026-12-26 | Look, GUI and sound before more loop work | Producer's instruction after the M1 playtest. |
| 2026-12-26 | Take the energy of "Steal an Egg", not its layouts or assets | The brief says everything must be original. |
| 2026-12-26 | Scenery and dressing are built on each client; the server only knows the plain boxes | Same physics as M1, and nothing decorative to replicate. |
| 2026-12-26 | Upgrades can be bought anywhere, not only at the stall | One tap from the HUD, and it works on phones. |
| 2026-12-26 | The best 8 banked pieces earn 0.5% of their value every second | Numbers keep moving while you climb. Tune with real play. |
| 2026-12-26 | The sea bounces you back, and a breeze turns gliders home | Nobody drowns or gets stranded. |
| 2026-12-26 | Shockwaves are hollow hoops | Filled rings covered the screen. |

## Setup

- Project folder: `C:\Users\joelw\Documents\RobAGiant`. Disk is the source of truth for code.
- Sync map: `src/Shared` to `ReplicatedStorage.Shared`, `src/Client` to `ReplicatedStorage.Client`, `src/Server` to `ServerScriptService.Server`.
- File names set the script type: `Name.luau` is a module, `Name.server.luau` a server script, `Name.client.luau` a client script.
- To set sync up again: select the three folders in the Explorer, right-click, Script Sync, Sync to, and choose `src` itself. Studio adds a subfolder per instance, so choosing `src/Shared` nests it twice. If asked, keep the **Disk version**.
- Asset ids: meshes and textures are in `src/Shared/PropDefs.luau`, sounds and music in `src/Client/Fx.luau`. The meshes were generated in Studio and are private to the producer's account.
- Studio MCP `screen_capture` leaves out BillboardGuis (loot labels, prompt rings, the BANK IT marker). Use a window screenshot to see them.
- Run one multi-client test per call. Two back to back left orphaned Studio windows.
- Multi-client tests: call `StudioTestService:ExecuteMultiplayerTestAsync(players, args)` through the Studio MCP. A server script reads `GetTestArgs()` and finishes with `EndTest(result)`.
