# Progress

Re-read this, [GAMEPLAY.md](GAMEPLAY.md) and [GDD.md](GDD.md) after any context compaction. GAMEPLAY.md is the current core loop and wins over the older passes below. Current milestone: **M2, levels and loot pass**. It lives on `main` at github.com/joelwoolley2025-prog/rob-a-giant. The harder wake pass below is on the `mac-setup-harder-wake` branch: it passes the bot tests on the Mac, but **nobody has played it yet**.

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

### Harder wake, race, dreams and Dream Dash pass (built and bot-tested 2026-12-26 on the Mac)

| Request | What was built |
|---|---|
| Snore much quieter | About a fifth of its old level (13 dB down), and duller |
| "You can literally just jump off the giant's hand" | His fists snap shut in the silence before he rises. Anyone in one is caught and has to wriggle free on the beat, or gets flicked across the island and loses the loot |
| Wrong theme music | Three licensed whistle-and-ukulele tunes that take turns: All Good Things, Feeling Fresh, The Right Stuff |
| Harder | Once up he throws boulders at anyone on the ground or in the air, and shakes off anyone not holding a wall. Tighter pry timing, louder mistakes, slower calming, faster fleas and grip loss, 4 minutes of sleep instead of 5 |
| More competitive | A heist race every night, scored on rarity so a level 1 can beat a level 25. Podium prizes, a crown for the winner, a board at camp, wins and best nights saved |
| More content | 7 more treasures (41 in all), a Rainbow version, 6 nightly dreams that bend the rules, 9 kinds of nightly job, three a night |
| Sub-game | Dream Dash: a timed cloud course through a portal at camp. 5 tiers, new courses daily, medals, today's best times. The server checks every gate |
| Better graphics | A livelier sea with foam and glitter, drifting clouds round his shoulders, birds, butterflies, grass, petals, fireflies, brighter late-afternoon light |

| Check, in Studio on the Mac | Result |
|---|---|
| Solo bot, level 1, 66 s with a wake | Pass, 3 banks, 0 errors, 60 FPS, caught in the fist and wriggled free |
| Solo bot, level 25, 66 s with a wake | Pass, 3 banks, 0 errors, 60 FPS |
| Not wriggling: flicked, knocked flat, back at camp | Pass |
| Standing on a shoulder when he shakes: thrown off, glider opens | Pass |
| Dream Dash tiers 1 and 5, run by the bot, gates checked by the server | Pass, gold in 20.8 s and 37.6 s |
| End of night: results, best night, new dream announced | Pass, solo |
| Tonight, Dream Dash, Upgrades and Settings windows opened by mouse; X closes them | Pass, after hiding Roblox's player list behind an open window |
| Phone layout, iPhone 13 simulated | Pass, after moving the menu out from under Roblox's buttons |
| All 91 meshes and textures, 3 tunes and the drums load in the new place | Pass |
| Every jump in 400 days of courses, all 5 tiers, by calculation | Pass |

**Fixed on the way:** the Dream Dash sweepers stood still (a CFrame rounds off huge angles), the bot could not walk with Roblox's newer player scripts, and real terrain water ended in a square corner, so the sea is drawn instead.

**Not tested:** how anything sounds, a real person playing, the race and crown with two or more players, Dream Dash tiers 2 to 4 in play, boulders on several players, real phones, saves (see "Studio can't use data stores yet" below).

### Knock him down, then rob him (built and bot-tested 2026-12-27)

The producer's second verdict on the loop: *"climbing an almost permanently sleeping giant to steal invaluable coins is not fun. overhaul the gameplay but ROUGHLY keep the them. but the music and graphics are great."* So the core loop is new; [GAMEPLAY.md](GAMEPLAY.md) describes it. The look and the tunes were left alone, apart from what the new loop needed (sore spots, weapons, mushrooms, new poses, a drum track only at rage 4 and 5).

| Check, in Studio on the Mac | Result |
|---|---|
| Solo bot, level 1, fresh start, 60 s | Pass: knocked him out, banked 4, 0 code errors, 59 FPS |
| Solo bot, level 25, 60 s | Pass: knocked him out, banked 3, 0 code errors, 59 FPS |
| Bot that never dodges or times anything | About 40% dizzy after 40 s, so roughly a minute and a half for a knockout (before the bar was cut from 45 to 38) |
| Level 25 at rage 5, Furious Giant | Not knocked out in 56 s, thrown off 5 times |
| Stomp, wave, slam, leap, boulder, swat, shake, flea bite | Each seen to hit |
| A hit scatters the stack, and it can be picked up again | Pass |
| Boulders bonked back | Pass, 12 of them; the last knocked him out |
| End of a night: new twist announced, rage back to 1 | Pass, solo |
| Powers, Upgrades and Tonight windows opened by mouse; a treasure put on and taken off, an upgrade bought | Pass |
| Phone layout, iPhone 13 simulated | Pass, after keeping pop-up cards off the Dodge button |
| Dream Dash tier 1 | Pass, gold in 12.5 s, after fixing a call to a function the rewrite had removed |
| Progress, by simulation of a good solo player | Belt 5 min, Pockets 8, Beard 30, Ears 72, Crown 109 |

**Not tested:** a real person playing it start to finish, two or more players together (shared bar, stealing scattered treasure, the podium), how the new sounds sit together, gamepad, real phones, Dream Dash tiers 2 to 5 since the change, saves.

## Next

1. Producer plays it. Is bonking up him fun? Is he too easy or too hard? Is the first minute clear without help?
2. Play with a friend.
3. Producer creates the five developer products.
4. Then: more moves for the high rage levels, a second giant.

## Known issues

- **A crew was once flung about 190,000 studs away.** Seen in 1 of the 5 lagged crew runs before the fix, as a helper joined a haul while the giant was awake. The cause is not proven. Players no longer collide with each other, speed is capped, and anyone past 1,500 studs goes back to camp. The cap has not fired since (2 runs). The lab bot keeps a flight recorder in case it returns.
- **Other players don't see your glider or your dodge**, only your bonks.
- **No sliding or rolling on loot yet.** Climb, carry and glide are simple code-driven arm poses, not finished animations. No pings or emotes. All are M2 or M3.
- **No true hit-stop or slow motion.** Roblox can't slow time, so a pry kicks the camera and a near miss drains the colour.
- **Poses are hard to judge under the producer's avatar bundle**, which hides most of the body. Check on a plain R15 character.
- **Material generation fails every time**, so surfaces use Roblox's built-in materials. The goblin mesh was refused by moderation, so it is built from parts.
- **The server trusts where a rider says they are.** It checks reach from that place, but not speed. Needs hardening by M5.
- **Big avatar accessories can fill the camera** at spawn.
- **Console noise that isn't ours.** An empty playtest already logs a `HttpRequestsCache` data store access message and an asset-type error for `203785492`. The place had no other scripts, so the source is outside our code and not yet traced. Any *other* message counts as a failure.
- **Studio can't use data stores yet.** Seen again in the new place on 2026-12-26: each playtest logs one `StudioAccessToApisNotAllowed` error and carries on. "Studio access to APIs" is off for this experience. Until then Studio playtests start from nothing. It is an experience setting, so the producer turns it on.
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
| 2026-12-26 | The fist is client-judged like stomps and fleas; the server only pays for an escape it saw start | Same trust as the rest of the wake. |
| 2026-12-26 | The race scores rarity, not coins | Otherwise the highest level always wins. |
| 2026-12-26 | No stealing from other players | The brief is co-op first; competition is a race. Producer can overrule. |
| 2026-12-27 | He is awake; players knock him down and rob him | Producer: "climbing an almost permanently sleeping giant to steal invaluable coins is not fun". |
| 2026-12-27 | One verb, BONK, with lock-on and a bounce | Works with one button on a phone, turns climbing into a chain, and does the prying too. |
| 2026-12-27 | The dizzy bar measures skill, power only changes coins and what you can crack | Friends of any level can play together, and nobody waits for the strongest player. |
| 2026-12-27 | Treasure has toughness, not a level lock | Anyone may try anything, and everybody's bonks add up. |
| 2026-12-27 | Every treasure has a power, up to five worn at once | Coins alone gave nothing to want. Copies add stars, so finding the same thing again is still good. |
| 2026-12-27 | Getting hit scatters your stack but never sends you home | The loss is the treasure, not your time. |
| 2026-12-27 | HEAVE, shared carrying, the fist, nose-hair wake, padlocks and the M1 lab probes are gone | They served the sleeping loop. All of it is in Git at `98a9ff7`. |

## Setup

This is the Mac setup. The project started on a Windows PC; nothing from that machine is needed any more.

**What is where**

- Project folder: wherever the repository is cloned on the Mac. Disk is the source of truth for code.
- Studio: `/Applications/RobloxStudio.app`. Its Claude connector is inside it: `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`.
- Studio's own logs: `~/Library/Logs/Roblox`.
- Git comes with Apple's command line tools. `luau`, `luau-compile` and `luau-analyze` come from Homebrew (`brew install luau`).

**Connect Studio to Claude**

1. Open Studio, sign in and open the place.
2. Click **MCP off** at the bottom right of Studio and turn on **Enable Studio as MCP server**. That also turns on sharing prompts with Roblox under **Data access**; turn it back off if you don't want it.
3. On the same page, turn on **Claude Desktop** under **Quick connect**, then restart Claude. By hand, the server's command is the `StudioMCP` path above.
4. If the tools don't appear, restart both Studio and Claude. A 401 from `StudioMCP` means the switch in step 2 is off.

**Set up Script Sync**

- Sync map: `src/Shared` to `ReplicatedStorage.Shared`, `src/Client` to `ReplicatedStorage.Client`, `src/Server` to `ServerScriptService.Server`.
- A new place needs those three folders made first. Select them in the Explorer, right-click, **Script Sync** > **Sync to...**, press Cmd+Shift+G and give the path of `src` itself. Studio adds a subfolder per instance, so choosing `src/Shared` nests it twice. Studio then asks which version to keep and **starts on "Studio version", which deletes every file**. Switch to **Disk version** first. macOS may ask to let Studio use the folder: allow it.
- To find a synced folder: right-click it, **Script Sync** > **Reveal in Finder**.
- File names set the script type: `Name.luau` is a module, `Name.server.luau` a server script, `Name.client.luau` a client script.
- Script Sync's options are in Studio Settings (Option+S).

**Good to know**

- Open new places from Studio's home screen, not File > New. On 2026-12-26 File > New started a second copy of Studio, which signed the first one out.
- The place is **Rob a Giant**, made on this Mac on 2026-12-26 and saved privately to the producer's account: place `72732668546150`, experience `10795047427`. Team Create is on, sharing its data for AI training is off. It holds only a baseplate, a spawn point and the three folders; the old "Untitled Experience" is left as it was.
- Script Sync does not survive a first save to Roblox. The place reopens without it, so link the three folders again.
- Solo bot tests: `StudioTestService:ExecutePlayModeAsync({ bot = "solo", players = 1, seconds = 60, level = 1, power = 1, stage = 1 })`. It stays in one window. `power` is a Bonker level, `stage` his rage, `koAt = 10` knocks him over after 10 s, `act = "Slam"` makes him do only that. Other bots: `"toddler"`, who never dodges or times anything, and `"dash"` with `tiers = "1,5"`. The result is printed as `LABRESULT {...}`.
- Multi-client tests open more copies of Studio. That has not been tried on this Mac, and a second copy is what signed the first one out.
- New places use Roblox's newer player scripts. A script that wants to walk the character has to call `Humanoid:Move` in `PreAnimation`; in `PreSimulation` it is ignored.
- Studio MCP mouse clicks land 58 pixels lower than where they are aimed: subtract the top bar.
- Checks without Studio: `luau-compile --binary <file>` catches syntax errors. `luau-analyze` doesn't know Roblox's types, so only its "Unknown global" lines mean much.
- Asset ids: meshes and textures are in `src/Shared/PropDefs.luau`, sounds and music in `src/Client/Fx.luau`. The meshes were generated in Studio and are private to the producer's account.
- Studio MCP `screen_capture` leaves out BillboardGuis (loot labels, prompt rings, the BANK IT marker). Use a window screenshot to see them.
- Run one multi-client test per call. Two back to back left orphaned Studio windows.
- Multi-client tests: call `StudioTestService:ExecuteMultiplayerTestAsync(players, args)` through the Studio MCP. A server script reads `GetTestArgs()` and finishes with `EndTest(result)`.
