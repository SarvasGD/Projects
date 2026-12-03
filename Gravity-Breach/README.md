# Gravity Survivor: Vertical Breach

**Current target:** a finite 10-wave vertical arena mission.  
**Status:** playable prototype / vertical slice; balance and browser feel still require playtesting.

## Project documentation
- [Game Design Document](docs/GDD.md) — intended game, mission flow, movement, combat and roadmap.
- [Research Index](docs/RESEARCH_INDEX.md) — structured source register with examined claims, design implications and caveats.
- [Technical Overview](docs/TECHNICAL_OVERVIEW.md) — code structure, current balance values and test checklist.

## Current prototype
- One-file HTML5 Canvas game: `index.html`.
- Bounded world: **2400 × 1350** units; no horizontal wrap or streaming in the first mission.
- Hand-authored platform layout with several different elevations.
- Ten waves: ordinary timed waves, mid-boss on wave 5, final boss on wave 10.
- Russian is the default language; an RU / EN switch is available.
- Whole-level navigation map opens with **Tab**, from the HUD map button, or from the pause screen.

## Desktop controls
- **WASD / arrow keys:** move.
- **Space / W / Up:** jump; hold while airborne for jetpack thrust.
- **Left mouse button:** jump / hold for jetpack.
- **Shift / right mouse button:** dash.
- **Tab:** map; **Esc:** pause.

Touch screens use drag for horizontal movement and upward drag for jump / jetpack. The virtual drag control is not used as desktop directional movement.

## Run
Open `index.html` in a modern browser. No external runtime libraries or build step are required.

## Contribution rule
When changing movement or combat values, update the matching balance table in `docs/TECHNICAL_OVERVIEW.md` and the design intent in `docs/GDD.md`. Add external research to `docs/RESEARCH_INDEX.md` with a clear statement of what was examined and why it matters. Do not copy a competitor's numbers directly into this game's coordinate system.
