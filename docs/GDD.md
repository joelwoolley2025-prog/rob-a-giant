# Rob a Giant! — Game Design Document

This is the producer's brief, kept word for word below. Changes agreed since then are listed first and win over the brief where they differ.

## Agreed changes since the brief

| Date | Change |
|---|---|
| 2026-12-26 | **Sharper twist: "Wake it on purpose."** Every rival sells "don't wake the giant". Here, crews can choose to wake it. The best loot only shakes loose while the giant is standing, so the server decides when to go loud. Noise and the maximum timer still wake it as the brief describes. Nothing else in the brief is dropped. Approved by the producer. |
| 2026-12-27 | **New core loop: "Knock him down, then rob him."** The producer played the sleeping version and said climbing him to steal coins that don't matter is not fun. He is now awake and hunting you; you bonk him dizzy, rob him while he is down, and run. It replaces the core loop, the server cycle, prying, noise, HEAVE, shared carrying and level-locked body parts below. The full design is in [GAMEPLAY.md](GAMEPLAY.md). The theme, look, music, revenue rules and engineering rules still stand. |

What the first twist added, to be tested in the M1 grey-box:

- **A deliberate wake.** A crew action on the giant fills the noise meter on purpose. It takes real effort, everyone sees it coming, and one player alone cannot use it to grief a full server.
- **Wake-only loot.** Some of the best pieces are stuck fast while the giant sleeps and shake loose when it stands.
- **A real decision.** Stay quiet and haul safely, or go loud for double pay and the best loot with a chance of being thrown off.

---

# The brief

Build "Rob a Giant!", a launch-ready Roblox game

You are the lead engineer, game designer and technical artist on this project. Build a complete, polished, original multiplayer Roblox game in the Studio place I have open, using the Roblox Studio MCP server and local Luau files under Git. I'm the producer: I test, publish and spend money. You do everything else.

The goal, in priority order

1. New players stay past 3 minutes and come back the next day.
2. They bring friends.
3. They're happy to spend, because what's for sale is good.

Reach and revenue follow from those three. Roblox's Home recommendations rank a game on play-through rate, first-play bounce, play days, playtime, co-play days and spend, so a weak first session limits everything after it.

This is a high-polish project. I'd rather have one giant that feels incredible than five that feel average. Make the visuals, motion and sound look and feel much better than a typical first version.

## 1. The game

**Pitch:** A mountain-sized giant is asleep in the middle of the map. The giant is the map. Climb it with your friends, pry off treasure bigger than you are, and get it home before it wakes up.

**Why this concept:** It joins two things players already choose (stealing and collecting valuables, and co-op survival with friends) in a setting that reads in one thumbnail. The spectacle comes from motion, scale, light and sound, which you can build well in code.

**What makes it different, and must stay true**

- You climb on a living body outdoors. This is not a stealth game set in a giant's bedroom.
- The terrain is alive. It breathes, twitches, sneezes, rolls and finally stands up.
- Big loot is physical. You carry it, roll it, drop it, slide down on it and glide with it.
- Waking the giant isn't "game over". It's the best minute in the game.

### Core loop (60–120 seconds)

1. Climb to a body zone. Higher zones hold better loot.
2. Pry loot free by holding, then releasing on the beat of the giant's snore. Good timing is quiet and fast; bad timing is loud.
3. Haul it down. Loot has weight. One player can manage small pieces; heavy pieces move faster with 2–4 carriers. Sliding, gliding and throwing are valid, funny and risky.
4. Bank it at your camp by the giant's feet. It goes on display and earns coins.
5. Upgrade, look up, and see the next thing you want.

### Server cycle (about 7–8 minutes, always running)

- **Asleep:** one shared noise meter for the server. Drops, bad pries and sprinting near the head raise it. It decays slowly.
- **Stirring (70%+):** snoring stutters, an eye twitches, the music thins out, small limb movements begin.
- **AWAKE (about 50 seconds):** the giant rises and the terrain rearranges with players on it. Loot banked during this window pays double. Knocked-off players ragdoll, drop what they're holding and respawn in 3 seconds. They never lose banked loot.
- **Back to sleep:** the giant settles in a different pose, with new routes and fresh loot.
- If players stay quiet, the giant still wakes on a maximum timer, so everyone sees the spectacle.

### Body zones for the launch giant

Hand (starter) → Boot → Pocket → Belt → Beard Forest → Ear Cave → Crown. Each has its own look, hazard and loot set. The Crown Jewel glows and is visible from spawn, so a new player understands the long-term goal in five seconds.

### Progression

- **Upgrades:** Strength, Grip, Quiet Boots, Bag, Glider, Grapple. Each visibly changes the character or how they move.
- **Collection:** about 45 loot items across 6 rarities, plus three natural variants (Golden, Cursed, Dreaming) that are visible in the world before you grab them. A collection book has set bonuses.
- **Camp:** loot is displayed at true relative size, so a rich camp is visible across the map.
- **Rebirth:** "Sail to a New Giant" gives a permanent multiplier, a title and a cosmetic. New giants are the update pipeline, so make the giant data-driven.
- **Reasons to return tomorrow:** a Dream Forecast board shows today's and tomorrow's scheduled Dream event (Gold Rain, Low Gravity, Tiny Giant and so on). Goblins polish displayed loot while you're away, capped at 8 hours. Daily quests take about 10 minutes. Missed days never cost the player anything.

### It must work at every population

- **1 player:** a goblin helper assists with heavy loot, and the cycle still delivers a wake. Most early servers will be nearly empty, so solo has to be fun.
- **2–4 friends:** the ideal experience. Shared carrying pays every carrier in full, with a small "crew" bonus.
- **Full server (start at 12):** chaos that stays readable.
- Many players can't use chat because of age checks. Give them pings, emotes and a "HEAVE!" button so co-op works without text.

## 2. The first three minutes

Roblox tracks bounces under 60 seconds and at 61–180 seconds separately. Build and instrument this timeline:

| Time | What happens |
|---|---|
| 0–5 s | Spawn in the giant's open palm. The camera reveals the whole sleeping giant and the glowing crown. No menus, pop-ups or loading walls. |
| 5–15 s | An oversized gold coin sits right there. One prompt, one input. |
| 15–40 s | Slide down the sleeve with it and bank it. Big payoff. |
| 40–60 s | First upgrade bought, and its effect is felt immediately. |
| 60–120 s | A heavier item. The goblin or another player helps. The first HEAVE lands. |
| 120–180 s | The palm twitches and tips the player off onto a safe slide: a taste of the wake. The next goal appears. |

Teach through staging and one short line at a time. A player who reads nothing should still succeed. Returning players skip all of it.

## 3. Game feel

Excitement comes from anticipation, skill, surprise and visible progress. Give every core action a full response (animation, sound, particles, camera, UI and haptics where supported) that starts within 100 ms on the client while the server confirms.

- **Pry:** rising creak, strain shake, a glow building on the snore beat, then a POP with a short hit-stop and debris.
- **HEAVE:** synced presses by carriers create a shockwave and a surge of speed. Pitch rises with each success in a row.
- **Bank:** loot slams onto its plinth, coins burst out and fly to the counter, the counter rolls up, and a chime steps up the scale with each streak.
- **Rare find:** a light column visible across the map and a server-wide callout naming the finder.
- **Wake:** silence for one beat, the eye opens, then drums. Low rumble, long shadows, wind, dust, and camera shake scaled by distance.
- **Near miss:** slow-motion flicker and a "CLOSE!" popup.
- **Failure:** always funny, never punishing. Ragdoll, a squeaky sound, back in 3 seconds.

**Pacing targets:** something small every ~10 seconds, a meaningful gain every ~60 seconds, a big moment every 3–5 minutes, a new unlock every 10–15 minutes in the first two hours. Aim for 15–25 minute sessions with a satisfying place to stop. Playtime past 60 minutes a day doesn't count toward ranking, so don't reward marathon play.

Include settings for reduced shake, reduced flashing, and separate music and effects volume.

## 4. Art and sound

**Direction:** storybook dusk. An overgrown giant with moss, wildflowers and tiny trees growing on its clothes; a warm lantern-lit camp at its feet; a deep violet sky.

- **Palette:** sky #2B2A5B, moss #6FA84B, clay skin #D98E5F, treasure gold #FFC83D, danger coral #FF5D5D, cream UI #FFF4DC. Gold is reserved for treasure and rewards, so the eye always finds it.
- **Shapes:** chunky, rounded, exaggerated. Strong silhouettes that read on a phone.
- **Lighting:** Roblox's best current lighting mode that still meets the performance targets, atmosphere, restrained bloom, colour grading that shifts with the sleep state.
- **Characters:** R15 only, with custom climb, carry, strain, slide, glide and ragdoll-recovery animations. R15-only is also a condition for Roblox's higher U.S. 18+ exchange rate.
- **UI:** a few large, tactile buttons, thumb-reachable, scaled for phone, tablet, PC and console. At most three persistent HUD elements during play.
- **Audio:** layered music that follows the sleep state, and a snore that works as the game's audible clock.

Use the MCP generation tools for hero props and materials, and procedural building for the giant and terrain. If you use Creator Store assets, check that they fit the style and strip every script inside them. Everything must be original: no existing characters, memes, brands or copied game layouts.

## 5. Revenue

Sell power sparingly, convenience fairly and self-expression generously. Free players must be able to reach everything that affects gameplay.

### At launch

- **Passes:** Goblin Porter (a second helper), Big Camp (more display space), Deluxe Glider (cosmetic trails and tricks), VIP (cosmetics, nameplate, small coin bonus).
- **Developer products:** a one-time Starter Bundle; coin packs scaled to progress; Dream Caller, which triggers a named Dream for the whole server and credits the buyer, so a purchase makes everyone happy; Second Wind, to get back up where you fell, at most once per wake.
- **Season Track:** free and paid lanes, fixed rewards visible in advance.
- **Private servers:** free, because playing with friends helps ranking.
- **After D7 retention is stable:** a monthly subscription.

### Rules

- No paid randomness at launch. That means no eggs, spins, crates, paid luck boosts or paid shop refreshes. Roblox requires exact odds disclosure for these and blocks them for some players through PolicyService. Skipping them keeps the shop identical for everyone. Rarity comes from the world, for free.
- No purchase prompt in the first 5 minutes unless the player opens the shop. No surprise prompts mid-action. No fake countdowns, fake discounts, guilt messages or confusing currency conversions. Many players are children, and this protects both them and the game.
- Every item shows exactly what it does before purchase.
- Read prices from Roblox at runtime and never hard-code them, so Managed Pricing can test prices by region.
- Receipt handling is idempotent and survives crashes, disconnects and server hops.

## 6. Engineering

- **Workflow:** scripts live on disk under Git and sync to Studio through Script Sync or Rojo; pick whichever works with this setup. World-building, asset generation and playtesting go through the Studio MCP. Commit at every working step.
- Check current documentation with http_get or the web before using any Roblox API you aren't sure of. Don't guess signatures.
- **Code:** strict-typed Luau, small modules, clear client / server / shared split. All balance values, loot, giants and Dreams are data tables.
- **Live tuning:** key values (noise rates, cycle length, payouts, onboarding variants) come from ConfigService with safe in-code defaults, so I can run A/B tests without a new build.
- **Security:** the server owns currency, loot, noise, upgrades and purchases. Validate and rate-limit every remote. Check distance, state and cooldown.
- **Data:** session-locked saves with retries, versioned schema, autosave and save on shutdown. Never overwrite a save that failed to load.
- **Analytics:** onboarding funnel for each row in section 2, economy sources and sinks, shop funnel, and custom events for first HEAVE, first wake survived, party size and rebirth.
- **Performance targets:** steady 60 FPS on a mid-range phone and at least 30 on a low-end one, playable within 10 seconds of joining. Use streaming, pooling and client-side effects, and cap particles.

**The biggest technical risk: players riding a moving giant.** Roblox characters aren't carried by anchored parts moved by CFrame. Prototype at least two approaches early (for example, physically driven segments using constraints, and client-side rider compensation that applies the segment's motion to the character). Compare them with several players and simulated lag, then keep the better one. **The second risk is several players carrying one object;** test that the same way.

## 7. Milestones

Before starting, write this brief into docs/GDD.md and keep docs/PROGRESS.md current (done, next, known issues, decisions). Re-read both after any context compaction.

- **M0: Setup and originality check.** Confirm the MCP connection and sync work. Search Roblox for the title and concept. If a close match with real traction exists, tell me and propose a sharper twist before building. Finish with a one-page plan.
- **M1: Grey-box fun test.** Plain parts only: one moving giant, climbing, prying, carrying, banking, noise, a wake. Solve both technical risks here. Then stop and ask me to play for 10 minutes. If it isn't fun in grey, art won't fix it. Give me five specific questions to answer.
- **M2: Vertical slice.** Hand, Boot and Pocket at final quality, with full feel, sound, UI and the first three minutes.
- **M3: Full launch content.** All zones, loot, upgrades, camp, collection, rebirth, Dreams, quests, and solo and co-op support.
- **M4: Shop, saves, analytics, live configs.**
- **M5: Polish and hardening.** Phone layout, performance, exploit attempts, empty server, full server, bad connection, leaving mid-purchase.
- **M6: Launch kit.** Create docs/LAUNCH.md containing:
  - Three title options, a description, and tags.
  - Five thumbnail and three icon concepts, with in-engine shots staged and captured for each. They must show real gameplay. Lead concept: a tiny player running with a giant ring while an enormous eye opens behind them.
  - Shot lists for ten vertical videos of 10–20 seconds, each with its hook in the first second.
  - A four-week update calendar. The second giant arrives in week 1 or 2.
  - A list of the exact steps only I can do (publishing, ratings questionnaire, verification, product creation, uploads, pricing).
  - A dashboard guide: which number to look at first, what counts as bad, and what to change in response.

## 8. How to work

- Tell me your plan in a sentence or two before each milestone, then get on with it. Between milestones, make reasonable decisions yourself and log them in PROGRESS.md.
- Stop for me only at the M1 playtest, before anything that publishes, spends Robux or money, or touches another place or my account settings, and when something blocks you that only I can fix.
- Look at your work. For anything visual, take screenshots from the player's camera at phone and desktop sizes, critique them honestly, then improve them. For anything that moves, record or step through it. "The script runs" doesn't mean "it feels good".
- Test in proportion. After a change, test what you changed. Run the full pass (solo, multiplayer, phone, clean console) at the end of each milestone.
- Be straight with me. Say what you tested, what you couldn't test, and what still feels weak. Don't mark anything complete with placeholders or console errors in it.
- Cut scope before cutting quality. If something has to go, drop a zone, never the first three minutes, the wake or the feel.

A milestone is done when it runs from a fresh join with no errors, works on phone and PC, works alone and with several players, has been looked at as well as tested, and is committed.

Start with M0 now.
