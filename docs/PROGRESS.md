# Progress

Re-read this and [GDD.md](GDD.md) after any context compaction. Current milestone: **M0 done, M1 next.**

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

## Next

M1, in this order:

1. Rider prototypes A, B and C on one shared giant motion, measured with several clients and simulated lag.
2. Shared-carry prototypes, same method.
3. Grey-box loop: climb, pry, carry, HEAVE, bank, noise, stirring, wake, new pose, goblin helper.
4. Smallest version of the deliberate wake.
5. Stop for the producer's 10-minute playtest with five questions.

## Known issues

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

## Setup

- Project folder: `C:\Users\joelw\Documents\RobAGiant`. Disk is the source of truth for code.
- Sync map: `src/Shared` to `ReplicatedStorage.Shared`, `src/Client` to `ReplicatedStorage.Client`, `src/Server` to `ServerScriptService.Server`.
- File names set the script type: `Name.luau` is a module, `Name.server.luau` a server script, `Name.client.luau` a client script.
- To set sync up again: select the three folders in the Explorer, right-click, Script Sync, Sync to, and choose `src` itself. Studio adds a subfolder per instance, so choosing `src/Shared` nests it twice. If asked, keep the **Disk version**.
- Multi-client tests: call `StudioTestService:ExecuteMultiplayerTestAsync(players, args)` through the Studio MCP. A server script reads `GetTestArgs()` and finishes with `EndTest(result)`.
