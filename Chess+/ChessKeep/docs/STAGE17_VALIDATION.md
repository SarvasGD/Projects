# Stage 17 — Procedural 3D Board and Piece Meshes

**Статус:** реализация добавлена в main (14.12.2026).
**Scope:** standalone renderer/scene under src/visual; no game-core or current 2D-client changes.

## Реализовано

- `BoardView3D.gd` — самостоятельный Node3D renderer, совместимый с BoardModel через `set_board_state()`; сигнал `square_clicked(position)` отдаёт координаты клеток.
- Доска произвольного размера W × H строится двумя индексированными ArrayMesh-поверхностями (light/dark), с основанием и декоративным кантом.
- Все шесть шахматных типов получили отдельные процедурные lathe-профили SurfaceTool и собственные детали: шар/навершие, зубцы ладьи, силуэт коня, митра слона, корона ферзя, крест короля.
- Поворот чёрных фигур обращён к центру доски.
- Сцена добавляет ортографическую камеру с подгонкой под viewport, DirectionalLight3D с тенями и WorldEnvironment.
- Луч камеры пересекается с локальной плоскостью доски; координаты преобразуются в ту же систему x=file, y=rank, что использует BoardModel. Mouse/touch используют общий путь.
- При наличии `assets/models/*.glb` автоматически подбираются имена вида `white_pawn.glb`, `w_pawn.glb`, `pawn_white.glb` или `pawn.glb`; модели нормализуются к общей высоте, procedural fallback остаётся для остальных.
- `Board3DScene.tscn` открывается с демонстрационной стандартной позицией; при подключении к матчу её заменяет вызов `set_board_state()`. Подключение к MatchScreen/DeckBuilder и переключатель 2D/3D не входят в Stage 17 — это Stage 19.

## Focused checks

`TestRunner.gd --stage17-only` содержит проверки:
- mapping центра и границ клетки для 8×8 и прямоугольной 4×8 доски;
- lathe mesh generation для pawn/rook/knight/bishop/queen/king;
- создание светлой/тёмной ArrayMesh поверхности на динамических размерах;
- загрузка Board3DScene как PackedScene.

Этот отчёт фиксирует реализованные проверки, а не утверждает PASS до фактического запуска Godot runner. Текущий репозиторий не предоставляет локальный Godot runtime в этом исполнении; проверка автоматической CI может прийти отдельно и не является блокером продолжения roadmap.

## Вне этапа

- PBR-шейдеры, 3D fog of war, дуговые анимации — Stage 18.
- Общий BoardContainer, переключение views и camera orbit gestures — Stage 19.
