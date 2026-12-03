# Research Index — Gravity Survivor: Vertical Breach

**Purpose:** compact, auditable memory of external design research for future chats and contributors.  
**Working rule:** check this index before launching broad searches again. Add a row whenever a new reference materially informs a decision. Record the precise aspect used, its application, and any caveat. A reference is not an instruction to copy the whole game.

## Comparative index

| Project / reference | Source | Examined | Applied or considered here | Why it matters / confidence |
|---|---|---|---|---|
| Brotato | [Wave scripting and spawns](https://teemo.dev/game-design/brotato/systems/wave-scripting-and-spawns/) | Wave duration, spawn groups, enemy cap, boss wave | Timed waves with separate spawn pacing; explicit wave endpoint | High for mechanics described; third-party reverse-engineering of game data, version-sensitive |
| Brotato | [Shop, economy and run structure](https://teemo.dev/game-design/brotato/systems/shop-economy-and-run-structure-reference/) | Inter-wave shop, run cadence and decisions | Upgrade choice between waves; remove choice overload from live combat | High for the described version; independent teardown |
| Brotato | [Waves reference](https://brotato.wiki.spellsandguns.com/Waves) | Standard 20-wave structure, final boss and endless continuation | Standard mission should end at a boss; endless mode stays separate | High for current wiki description; does not prove a 10-wave variant is ideal |
| Brotato | [Enemy behaviour and attacks](https://teemo.dev/game-design/brotato/systems/enemy-behaviour-and-attacks/) | Enemy movement archetypes, attack styles and spacing | Use a few distinct readable behaviours before adding complex steering | Medium-high; third-party system reconstruction |
| Brotato | [Stats and formulas](https://teemo.dev/game-design/brotato/systems/stats-and-formulas-reference/) | Movement, damage, stats and danger scaling | Keep movement, damage, attack speed and other stats independent | Medium-high; formulas depend on build/version |
| Brotato | [Design overview notes](https://teemo.dev/game-design/brotato/design/overview-notes/) | Overall loop, upgrades, materials and shops | Fast wave → decision → next wave rhythm | Medium-high; synthesis based on game data |
| Brotato | [Review, GamesAsylum, 6 Feb 2024](https://www.gamesasylum.com/2024/02/06/brotato-review/) | Critic observations about brisk waves, frequent choices and repetition | User enjoyment aligns with the short-wave structure; repetition remains a risk to avoid | Medium; one critic's experience, not a general player study |
| Brotato | [Steam page](https://store.steampowered.com/app/1942280/Brotato/) | Product positioning and public review snapshot | Product reference and audience context only | Useful as current product source; review ratings are a snapshot, not design proof |
| Vampire Survivors | [Core gameplay loops](https://teemo.dev/game-design/vampire-survivors/systems/core-gameplay-loops/) | Micro / meso / macro progression, pickups, level-ups and boss events | Maintain layered progression even in a shorter mission | Medium-high; independent teardown |
| Vampire Survivors | [Difficulty and pacing](https://teemo.dev/game-design/vampire-survivors/systems/difficulty-pacing-and-tension-management/) | Enemy schedules, difficulty ramps, stage events | Design pressure in phases; do not flood the arena at a constant extreme rate | Medium-high; independent teardown |
| Vampire Survivors | [Level, world and encounter design](https://teemo.dev/game-design/vampire-survivors/systems/level-world-encounter-design/) | Stage topology and how arena geometry changes positioning | Different platform layouts can create distinct map types | Medium-high; independent teardown |
| Vampire Survivors | [Stages and enemies reference](https://teemo.dev/game-design/vampire-survivors/systems/stages-and-enemies-reference/) | Stage-specific spawn timing and enemy mixes | Spawn budgets and enemy types should be authored by phase | Medium-high; independent teardown |
| Vampire Survivors | [Weapons reference](https://vampire.survivors.wiki/w/Weapons) | Damage, projectile speed, cooldown, amount, pierce and floating damage display | Keep weapon parameters independent; do not infer actual random hit damage from floating numbers | High for mechanics described in the current wiki; check game version |
| Vampire Survivors | [Base damage](https://vampire.survivors.wiki/w/Base_Damage) | Base weapon damage and damage scaling | Avoid changing base damage, speed and cadence together | High for listed values/mechanics; values can change between updates |
| Vampire Survivors | [Speed](https://vampire.survivors.wiki/w/Speed) | Movement and projectile speed relationships | Separate character movement speed from projectile velocity | High for reference definitions; not directly comparable in our world units |
| Vampire Survivors | [Milky Way Map](https://vampire.survivors.wiki/w/Milky_Way_Map) | Pause-menu map and object markers | Whole-level map with player, objects and pickups; useful for route orientation | High for feature description; our map is available earlier because vertical traversal is central |
| Vampire Survivors | [Stage / encounter teardown](https://teemo.dev/game-design/vampire-survivors/) | Stage variety and run structures | Do not reduce the entire game to a featureless timer; use authored stage events | Medium-high; third-party synthesis |
| Genre history | [University of Tampere / PlayLab commentary](https://blogs.tuni.fi/playlab/game-related-media/vampire-survivors-a-humble-game-that-took-the-video-game-industry-by-storm/) | Context around Magic Survival (2019), Vampire Survivors and genre influences | Avoid calling Vampire Survivors the first game in the broad auto-attacking survival formula | Medium; educational commentary, not exhaustive genre historiography |
| Genre history | [NME interview with Vampire Survivors creator](https://www.nme.com/features/gaming-features/vampire-survivors-creator-luca-galante-talks-quitting-his-job-to-fulfil-his-promise-3153107) | Creator context, inspirations and auto-attack / movement design | Understand the lineage and creator intent; not a balance specification | Medium; interview with creator |
| Future art direction | [Xbox Wire: Starfield Direct / art direction](https://news.xbox.com/en-us/2023/06/11/starfield-direct-video-series/) | NASA-punk concept: grounded, tangible, relatable space technology | Candidate direction for a future redesign; not yet implemented | Medium-high for Starfield's stated art direction, not evidence that the aesthetic suits this game |

## Findings used for current decisions

### 1. Why the first mode is finite
Brotato's standard run is structured around twenty waves, shops / decisions between waves and a final boss. This creates a clear sequence of goals and natural points to think about upgrades. The current prototype uses ten waves only as a deliberately smaller first vertical slice. It is not claiming that ten waves is optimal or that Brotato's exact durations should be transplanted.

Vampire Survivors is not devoid of structure: its stages have enemy schedules, events, bosses and distinct arena layouts. The difference is that its typical run is more continuous. The current project borrows selected auto-attack / movement loops but chooses a shorter, explicit mission endpoint.

The user's reported preference for Brotato is valid product evidence for this project's desired feel. It does not prove that Vampire Survivors is objectively worse or that its success was only because it appeared early.

### 2. Damage variation and hit-count targets
The Vampire Survivors weapon reference describes small variation in floating damage-number presentation; it should not be misrepresented as true random weapon damage. This project intentionally experiments with a real ±10% hit roll and a 6% critical roll to make hit-to-kill thresholds less deterministic. Measure the actual distribution (2 / 3 / 4 hits) before treating it as successful.

### 3. Enemy AI: Pareto order
Prioritise:
1. A distinct role and readable silhouette.
2. A telegraph before a leap or other high-mobility attack.
3. Independent cooldowns; no synchronized response to the player's jump.
4. Simple crowd separation.
5. An authored spawn budget.

Complex pathfinding is a later problem. A yellow climber should react only to a player who has actually reached and held a higher platform, not to the jump button itself.

### 4. Maps and routes
Vampire Survivors' Milky Way Map can be opened from the pause menu and marks player position and stage items / pickups. The first Gravity Breach map is available from the HUD and pause because the full 2400×1350 platform arena is an active navigation problem. It also draws the current camera viewport so the player can see where they are in the whole level.

### 5. Art direction
NASA-punk is a grounded retro-futurist direction associated with Starfield's art direction: tangible technology and an extrapolation of familiar space hardware rather than neon cyberpunk. Applying it well requires more than recolouring the current scene; it affects environment construction, enemy/player assets, lighting, VFX, HUD and sound. It remains deferred until the gameplay slice is stable.

## Research protocol for the next contributor

For every new source, add one row with:
- The specific project / system examined.
- A direct URL to the source.
- The exact mechanics or design question studied.
- The decision this informs in Gravity Breach.
- Confidence, date/version sensitivity and important caveats.

Prefer primary sources for facts, independent teardown for reverse-engineered mechanics, and reviews / forums only for player-experience hypotheses. Never copy movement or damage numbers across games without normalising coordinate scale and simulation timing.

## Next questions worth researching
- Damage / survivability pacing in Brotato at waves 1–5 and how shops change expected build power.
- Platformer jetpack resource curves and how often a player can safely repeat a vertical transfer.
- Enemy telegraph and crowd steering patterns for 2D horde games.
- Moving-platform readability and collision/carrying rules.
