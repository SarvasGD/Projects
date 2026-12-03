# Game Design Document — Gravity Survivor: Vertical Breach

**Version:** 0.1  
**Status:** playable prototype / first vertical slice  
**Scope:** first complete mission; not final content or final balance.

## 1. Product intent

A science-fiction action-survivor with light platforming. Weapons automatically target and fire; the player controls positioning, movement, vertical route and enemy approach angles. The first mode is a finite mission with authored escalation and a clear completion condition rather than an endless survival timer.

**Player fantasy:** a breach specialist pushes through a sealed industrial megastructure, survives waves of hostile machines, builds an automated weapon loadout, and destroys the facility core.

The intended pacing takes more from Brotato's short waves and explicit inter-wave decisions than from a long, continuous Vampire Survivors-style run. This is a product direction informed by the project's current design preference, not a claim that one game is objectively superior.

## 2. Core mission loop

1. Choose one starter weapon.
2. Survive a timed enemy wave while moving between platform tiers.
3. Defeat enemies and collect XP.
4. Choose one explicit upgrade. Level-up choices pause combat.
5. When a regular wave ends, clear the remaining minor enemies, give a modest repair and present one intermission upgrade.
6. Defeat the elite guardian on wave 5.
7. Defeat the Core Warden on wave 10 to complete the mission.

The ten-wave structure is a short validation slice. Brotato's standard structure is twenty waves; the prototype intentionally starts smaller to test pacing and the vertical-arena combat loop before committing to a longer run.

## 3. Mission structure

| Wave | Encounter | Design purpose |
|---|---|---|
| 1–2 | Timed low-density crawlers | Teach movement, auto-targeting, the arena and resource collection |
| 3–4 | Introduce flyers and climbers | Add aerial and vertical pressure with clearly different behaviours |
| 5 | Elite guardian with limited reinforcements | Mid-run build check and a boss cache |
| 6–9 | Mixed groups; brutes enter late | Check build growth without uncontrolled spawn density |
| 10 | Core guardian and reinforcements | Mandatory final objective; victory after boss defeat |

Prototype timer targets for regular waves: 20 seconds for wave 1, then +5 seconds per wave, capped at 60 seconds. Boss waves have no survival countdown and end when their boss is defeated. These are tuning starting points, not established ideal values.

## 4. Arena and platform topology

- Initial bounded arena: **2400 × 1350** world units.
- No horizontal wrap and no streaming infinite terrain in the standard mission.
- The current arena uses a fixed hand-authored platform layout with several elevations rather than four perfectly level platform rows.
- A whole-level map shows the player, current camera rectangle, platforms, enemies, XP and caches.
- Platform height variation should produce choices and alternate routes, not random awkward gaps. Reachability needs to be checked against the base jump / jetpack envelope.

### Planned stage variants
Different mission maps can use different topology:
- **Vertical route:** staggered ascending ledges and transfer gaps.
- **Open chamber:** larger platforms and multiple viable paths.
- **Horizontal corridor:** long lateral traversal with sparse vertical layers.
- **Endless traverse:** a separate ruleset with a moving camera and streamed terrain. It is not the standard mission.

### Moving platforms — planned
Add after the static platform graph and base movement are stable:
- Horizontal shuttles.
- Vertical lifts.
- Cyclic / route-based platforms.
- Later, platforms that move only after activation or respond to the environment.

Acceptance criteria: direction and timing are readable before landing; carrying the player is stable; moving platforms do not create unavoidable damage or softlocks; routes are shown clearly on the map.

## 5. Player controls and movement

### Desktop
- WASD / arrow keys: horizontal movement.
- Space / W / Up: jump; holding while airborne applies jetpack thrust.
- Left mouse button: jump / hold for jetpack.
- Shift or right mouse button: dash.
- Tab: map; Esc: pause.

The earlier desktop virtual joystick was imprecise. Drag input remains a touch-first interaction and is not the desktop movement method.

### Jetpack
The jetpack is a constrained movement resource, not a flight mode. Baseline tuning targets:

| Parameter | Prototype target |
|---|---:|
| Fuel / capacity | 14 / 14 |
| Fuel consumption while thrusting | 40 per second |
| Grounded recharge | 4.5 per second |
| Passive in-air recharge | 0 |
| Thrust acceleration | 1950 |
| Upward velocity cap | −460 |
| Base horizontal run speed | 320 |
| Dash speed / duration / cooldown | 680 / 0.13 s / 2.35 s |

The player should be able to make a useful vertical transfer, then commit to landing and waiting for recharge. The system should not allow sustained hovering or repeated near-free boosts. Upgrades are modest and explicit: the auxiliary capacitor adds 2 fuel and a small recharge bonus; vector thrusters add lift without reducing fuel cost.

Passing down through solid platforms is not a base mechanic and is not offered as a perk in this build.

## 6. Weapons and combat balance

### Global rules
- Weapons automatically target; player positioning determines approach and combat geometry.
- Damage, projectile speed, cadence, projectile count and pierce are separate variables. Do not silently buff several at once.
- A standard projectile does **not** pierce by default. An explicit, named card unlocks one extra target.
- Ordinary weapon levels must not silently add an early fan of projectiles or a large cadence increase.
- The upgrade screen displays the installed loadout and a translated description of every offered card. Switching language must not regenerate or reroll the offer.

### Starter Pulse Cutter tuning target

| Parameter | Target |
|---|---:|
| Base damage | 40 |
| Basic crawler HP at wave 1 | 110 |
| Per-hit random factor | 0.90–1.10 |
| Critical chance | 6% |
| Critical multiplier | 1.65× |
| Base firing interval | 0.78 s |
| Projectile speed | 800 world units/sec |
| Default pierce | 0 |
| Automatic multi-shot | none |

This deliberately creates variable kill breakpoints: usually three hits, occasionally two after a high/critical roll, and sometimes four after low rolls. Actual hit-count frequencies must be recorded from simulation and real playtests before these numbers are treated as balanced.

Important research caveat: Vampire Survivors' damage-number display may show small cosmetic number variation; the cited mechanics reference describes fixed underlying weapon damage. The actual damage roll and critical chance above are project-specific mechanics, not copied from Vampire Survivors.

### Secondary weapons
- **Cluster bombs:** group damage, but modest base cadence and no escalating cluster count at low levels.
- **Orbital saw:** one blade initially; extra blades only at higher weapon levels. Keep per-target repeat damage bounded.
- **Orbital strike:** high burst but long cooldown. Upgrade damage gradually, not by large per-level multipliers.

## 7. Enemy roles and Pareto priorities

| Archetype | Role | Behavioural rule |
|---|---|---|
| Crawler (red) | Basic ground pressure | Approaches the player's horizontal position; does not leap to mirror the player's jump |
| Climber (yellow) | Vertical threat | Only reacts after a grounded player remains on a nearby higher tier; has a visible wind-up and an individual randomized cooldown |
| Flyer (purple) | Aerial flanker | Closes distance more slowly and follows a diagonal approach rather than instantly matching the player |
| Brute (orange) | Slow tank | Higher health, slower approach and stronger contact pressure |

Order of work (Pareto):
1. Distinct role and silhouette.
2. Predictable telegraph before high-mobility actions.
3. No synchronized mass jump response to one player input.
4. Basic crowd separation so enemies do not occupy one point.
5. Controlled spawn budget, independently of per-enemy speed and HP.

Do not build elaborate pathfinding until these fundamentals work. Yellow climbers should not react merely because the player presses jump; the player must have reached and remained on a higher platform, and the enemy must be ready.

## 8. Progression and readability

- Upgrade screens pause all hostile movement.
- Current weapon and module levels are displayed above the offer cards.
- RU/EN language switch remains accessible; Russian is the default.
- Jet fuel and health have separate bars.
- Map is an explicit navigation panel, available from the HUD, Tab and pause.
- The selected perk should be confirmed with its localized name and effect.

## 9. Audio safety

Reward and boss sounds share a conservative master gain and compressor. Pickup and boss cues have reduced source levels. New audio must leave headroom and must not create a sudden, sharply louder transient than normal weapon fire. Actual perceived loudness still requires listening on speakers/headphones.

## 10. Art direction

**Deferred for now:** grounded retro-futurist / NASA-punk direction. This is not a quick palette change: it affects environment materials, character and enemy design, lighting, VFX, HUD, and sound identity. Keep the current art unchanged until the first mission and combat readability are validated.

## 11. Roadmap

| Priority | Feature | Status / acceptance criteria |
|---|---|---|
| P0 | Real desktop browser playtest | Not yet performed by the assistant; verify keyboard, left-click jetpack, dash, camera and hit feedback |
| P0 | Combat telemetry | Record hits-to-kill, damage per minute, incoming damage, fuel downtime and wave survival |
| P0 | Full mission test | Verify 10 waves, wave 5 elite, wave 10 final boss, defeat and victory |
| P0 | UI comprehension | Verify RU/EN cards, current build summary and map work without rerolling offers |
| P1 | Moving platforms | Horizontal, vertical and cyclic movement; readable routes and stable carrying |
| P1 | Additional map topologies | Vertical route, open chamber, horizontal corridor |
| P1 | 20-wave mode | Consider after the 10-wave slice has convincing pacing |
| P1 | Separate endless mode | Optional mode; do not make standard mode endless |
| P2 | Meta progression / unlocks | Only once short-run balance and replay value are demonstrated |
| P2 | NASA-punk art direction | Full visual pass, deferred |
| P2 | Additional enemy roles and bosses | Add only where they create a distinct decision |
