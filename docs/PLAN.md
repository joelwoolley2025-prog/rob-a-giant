# One-page plan

Written at the end of M0, 2026-12-26. The full brief is in [GDD.md](GDD.md); live status is in [PROGRESS.md](PROGRESS.md).

## What we're making

A sleeping giant is the map. You climb it with friends, pry off treasure bigger than you are, and haul it home. **Our twist: rivals all say "don't wake the giant". Here, crews can choose to wake it**, because the best loot only shakes loose while it stands.

## Where we stand against other games

Numbers are from Roblox's public search and game pages on 2026-12-26.

| Game | Visits | Playing | How close |
|---|---|---|---|
| Shave the Giant! | 6.9M | ~1,400 | You climb a sleeping giant's head with friends, but to cut hair. No stealing, noise or wake in its description. **The only one with real traction.** |
| Dont Wake The Giant | 47K | 1 | Steal treasure in a sleeping giant's bedroom, with noise and hiding. |
| Steal from the Giant | 34K | 15 | Bedroom, noise meter, carry loot home. |
| Rob A Giant | 6.5K | 0 | Our title. A giant's house, floor by floor. |
| Climb a Giant | 2.3K | 5 | Climb wandering giants, take eggs off their crowns, glide home. |
| Rob the Giant | 2.2K | 5 | Nearly our title. A giant's kitchen with a noise meter. |
| Climb the Sleeping Giant | 568 | 0 | **Nearly our loop:** climb boots, belly and beard under one shared sleep meter. |

What this means:

- **The setting works.** "Climb a sleeping giant with friends" has a recent hit.
- **The basic loop is not unique.** The moving body, physical loot and the chosen wake have to carry the difference, and the first thumbnail has to show the giant *standing up*.
- **The title needs another look at M6.** "Rob a Giant!" stays as the working title. It would share search results with two near-identical names.

## Build order

| Milestone | The question it answers |
|---|---|
| **M1 Grey-box** | Can players ride a moving giant and carry loot together, and is it fun in plain parts? **Stops for your playtest.** |
| **M2 Vertical slice** | Are the first three minutes, Hand, Boot and Pocket good enough to launch? |
| **M3 Full content** | All zones, about 45 loot items, upgrades, camp, collection, rebirth, Dreams, quests |
| **M4 Business layer** | Shop, saves, analytics, live configs |
| **M5 Hardening** | Phones, performance, exploits, empty and full servers, bad connections |
| **M6 Launch kit** | Titles, thumbnails, video shot lists, update calendar, dashboard guide |

## M1 in detail

**1. Riding the giant (biggest risk).** The giant's pose will be a pure function of server time and sleep state, so every machine can work out the same pose without streaming dozens of moving parts. Three ways to carry players are tested on that same motion:

| | Approach | Main worry |
|---|---|---|
| A | Physics-driven segments held by constraints | Heavy parts shoving players, server cost, jitter under lag |
| B | Scripted segments, with each client adding the segment's motion to its own character | How riders look to *other* players |
| C | Roblox Server Authority, moving the giant inside the predicted simulation | Newer system with strict rules, and it changes how carrying works |

*Pass mark:* on a standing-up giant at 150 ms simulated delay, riders drift under 0.5 studs from where they stand, nobody falls without a gameplay reason, and other players appear within 1.5 studs of their true spot. If two pass, the simpler one wins.

**2. Several players carrying one object.** Server-owned loot whose speed depends on total strength, compared with loot owned by the lead carrier. Same lag, same multi-client test, including a carrier leaving mid-haul.

**3. The loop in grey.** Climb, pry on the snore beat, carry, HEAVE, bank, noise meter, stirring, wake, settle in a new pose, and a goblin helper for solo play.

**4. The twist, smallest version.** A crew action that wakes the giant on purpose: first idea is HEAVE-ing on a nose hair until it sneezes awake. To stop one player spoiling a full server, the number of pullers needed grows with player count, everyone gets a clear warning, and it is locked early in each sleep.

**Not in M1:** art, sound beyond placeholder beeps, saves, shop, more than one giant.

## Biggest risks

1. **Riding the giant feels bad.** Tested first. If nothing passes, limb motion during the wake gets slower and larger before anything else is built.
2. **Waking on purpose spoils quiet play.** Playtested in M1. If it does, it becomes a vote or is cut, and the brief's normal wake stands.
3. **Phone performance** with a giant this size. Part budgets are set in M1, before any art exists.
4. **Scripted tests reach 8 clients, not 12.** Full-server behaviour needs a private test server with real players in M5.
