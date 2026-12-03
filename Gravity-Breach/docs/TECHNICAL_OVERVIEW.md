# Technical Overview and Balance Baseline

## Runtime
- `index.html`: single-file HTML5 Canvas game; no external runtime libraries or build step.
- World: **2400 × 1350** units; viewport: **1600 × 1000**.
- Bounded horizontal arena; no wrap or streamed infinite chunks in the standard mission.
- Fixed, hand-authored platforms at varied heights.
- Standard mode: ten waves; wave 5 elite boss; wave 10 final boss.
- RU default / EN optional. Language switching should not rebuild or reroll upgrade offers.

## Input
- Desktop: WASD / arrows move, Space / W / Up jump and hold for jetpack, left mouse jump/jetpack, Shift or RMB dash.
- Touch: pointer drag moves horizontally; drag upward to jump / jetpack.
- Tab / HUD button opens the full map; Esc pauses or closes map.

## Movement baseline
| Parameter | Current target |
|---|---:|
| Horizontal top speed | 320 |
| Jump impulse | −330 |
| Gravity | 1750 |
| Jet fuel / capacity | 14 / 14 |
| Jet fuel use | 40 per second |
| Ground recharge | 4.5 per second |
| Passive in-air recharge | 0 |
| Jet thrust | 1950 |
| Upward velocity cap | −460 |
| Dash speed | 680 |
| Dash duration | 0.13 s |
| Dash cooldown | 2.35 s |

These values are a conservative tuning pass; they have not been validated by a full browser playtest. Recharge from empty should take about 3.1 seconds on the ground, before perks.

## Pulse Cutter baseline
| Parameter | Value / target |
|---|---:|
| Base damage | 40 |
| Wave-1 crawler HP | 110 |
| Random damage multiplier | 0.90–1.10 |
| Critical chance | 6% |
| Critical multiplier | 1.65× |
| Fire interval | about 0.78 s |
| Projectile speed | 800 world units/sec |
| Default pierce | 0 |
| Automatic extra projectiles | none |

The expected qualitative target is usually three hits, occasionally two when a critical roll combines with a high ordinary roll, and sometimes four from low rolls. The actual probability distribution must be measured, not inferred from these rough bounds.

### Weapon tuning principles
- Do not silently add piercing as a weapon level is gained.
- Penetration is a named option in the upgrade menu.
- Keep damage, fire cadence, projectile speed and projectile amount independent.
- Bombs, saws and orbital strike also received conservative tuning: low early projectile counts, smaller level scaling and longer cooldowns.
- Avoid giving every weapon both extra projectiles and a faster firing cycle at early levels.

## Enemy baseline
| Type | Approx. HP | Speed | Role |
|---|---:|---:|---|
| Crawler | 110 | 132 | Basic ground pursuit |
| Climber | 132 | 112 | Waits for a stable player-above condition, then telegraphs before jumping |
| Flyer | 118 | 128 | Slower diagonal aerial pressure |
| Brute | 255 | 58 | Slow tank |

Enemy HP scaling is mild. Spawn intervals depend on wave, separately from per-enemy speed and health.

### Climber decision rule
- Player must be grounded and at least ~115 world units above the climber.
- Player must remain above it nearby for around 0.78 seconds.
- Climber shows a ~0.58-second anticipation cue.
- Each climber has its own randomized multi-second cooldown.
- The jump should not be synchronised with the player's own jump input.

## Wave schedule
| Wave | Duration / condition |
|---|---|
| 1 | 20 seconds |
| 2 | 25 seconds |
| 3 | 30 seconds |
| 4 | 35 seconds |
| 5 | Elite boss, defeated to progress |
| 6 | 45 seconds |
| 7 | 50 seconds |
| 8 | 55 seconds |
| 9 | 60 seconds |
| 10 | Final boss, defeated for victory |

Boss waves have no ordinary survival timer. Standard waves have a modest spawn cadence and clear remaining ordinary enemies at the intermission boundary. This schedule is a test structure only; tune against actual run duration and build power.

## Audio
- Sources route through a shared master gain (~0.38) and a dynamics compressor.
- Pickup / damage / boss source volumes are reduced.
- Level-up cue also uses a lower gain.
- Actual perceived loudness still needs listening on desktop speakers / headphones; code-level gain is not a substitute for hearing the mix.

## Validation checklist
1. Run in a real browser: test WASD, jump, jetpack, left-click jetpack, dash, pause and map.
2. Record crawler hit-count distribution (2 / 3 / 4 shots) with critical and non-critical hits separated.
3. Verify no basic weapon pierce before selecting the piercing card.
4. Measure wave-1 kill rate, enemy density and damage taken.
5. Measure jetpack ascent, fuel uptime, grounded recharge and how many tiers are reachable.
6. Check yellow climbers individually telegraph and do not mass-jump when the player jumps.
7. Verify full ten-wave progression, mid-boss, final boss, defeat and victory.
8. Switch RU/EN while an upgrade offer is open; cards must remain the same.
9. Verify map markers, viewport rectangle and map open/close state from both pause and active play.
10. Listen to pickup, boss and level-up cues at normal system volume.

**Verification caveat:** JavaScript syntax parsing and mocked runtime checks do not replace a real browser visual / audio playtest. Record actual browser test results here after they are performed.
