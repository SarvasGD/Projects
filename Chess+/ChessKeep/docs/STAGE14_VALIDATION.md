# Stage 14 — Responsive UI Validation

**Статус:** реализация внесена; профильная автоматическая проверка ожидает запуска CI.
**Scope:** MainMenu, MatchScreen, DeckBuilderView, SiegeModeView, TrainingView; `project.godot` stretch settings.
**Целевая среда:** Godot 4.7.2, headless smoke/regression; desktop and portrait viewport layouts.

## Реализовано

- `window/stretch/aspect = expand` alongside `canvas_items`.
- Shared `ResponsiveLayout.gd` breakpoint and touch-target policy (buttons at least 48×48 px).
- Main menu reflows and centers its content within the current viewport.
- Deck Builder stacks board and sidebar on portrait screens.
- Training changes option/action rows to vertical layout on portrait screens and keeps the content scrollable.
- Siege adds a scrollable root layout and portrait assignment controls.
- MatchScreen moves the tempo/timer HUD above a full-width board on portrait screens and restores the desktop sidebar when rotated back.
- TestRunner adds `--stage14-only` and responsive smoke checks to the full regression path.

## Automated checks

| Check | Expected |
|---|---|
| All five scenes load | PASS |
| Main menu remains within portrait viewport | PASS |
| Deck Builder portrait stack and touch targets | PASS |
| Training portrait rows and touch targets | PASS |
| Siege portrait assignment row and touch targets | PASS |
| MatchScreen portrait HUD/board and desktop restore | PASS |

CI result and verified commit will be recorded after the workflow completes. Manual visual acceptance on a physical Android device is not claimed.
