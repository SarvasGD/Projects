# Stage 19 — Shared 2D/3D Board and Final MVP Integration

**Статус:** реализация добавлена в main (14.12.2026).  
**Scope:** shared board presentation, both board screens, user renderer preference and 3D camera input. Game rules and offline-first model ownership remain unchanged.

## Реализовано

- BoardContainer.gd creates the 2D renderer and a 3D renderer inside SubViewportContainer / SubViewport; it forwards one shared BoardModel, active side, visibility, selection and legal destinations to both views.
- MatchScreen.tscn and DeckBuilderView.tscn attach BoardContainer.gd directly to their board Control nodes. Their controllers use the facade API and one relayed square_clicked signal; this preserves the script class when screens are instantiated by Godot UI smoke tests.
- The board toolbar toggles Вид: 2D / Вид: 3D; the renderer preference is saved in ProfileManager. Existing v1 profiles without a view field load as 2d.
- BoardContainer consumes EventBus board, piece and terrain events. Batched piece movement notifications are coalesced and sent to both renderers using id/from/to.
- A reset-camera button is visible in 3D mode. Right-mouse drag and two-finger swipe orbit the isometric camera; a single tap remains a board click.
- The 3D viewport stays behind the reserved toolbar strip so the toggle never covers playable cells; the shared control keeps a 280 px minimum board width for compact portrait layouts.
- BoardView3D now rebuilds procedural/external piece nodes only when the visual piece signature changes. A second UI refresh no longer cancels an active move Tween. When BoardContainer supplies the initial model after the 3D node is ready, the camera fits the new board dimensions instead of retaining its uninitialized origin pose.
- The event-bus renderer sync does not move model ownership into presentation code. MatchScreen / DeckBuilderView still own and mutate their respective model/setup engines.

## Focused checks

TestRunner.gd --stage19-only contains contracts for:
- new-profile default and renderer preference save/reload/migration;
- both renderer instances receiving the same BoardModel;
- both parent scenes retaining the BoardContainer script on their board nodes;
- legacy MatchScreen / DeckBuilder smoke paths updated to the facade and mobile layout contracts;
- first-model camera fit after BoardView3D has already entered the scene tree;
- switching 2D → 3D → 2D without replacing the model;
- EventBus subscriptions for board and move events;
- 3D camera reset target being present.

CI found and corrected the Node3D viewport/ConeMesh API mismatches, BoardContainer autoload compilation, and an empty duplicate BoardGeometry node shadowing the populated geometry in the same frame. Stage18/19 runtime checks now run after the SceneTree has completed initialization, ensuring newly added views have entered the tree and executed _ready() before their visual state is asserted. Focused runner checks explicitly fail when renderer scripts cannot instantiate. Visual acceptance through Phase 1, merge, Phase 2, export, and stable 60 FPS in GL Compatibility remains separate from headless CI. TestRunner remains command-line only; there are no TestRunner controls embedded in game scenes.

## Remaining platform verification

The final Godot 4.7.2 CI run confirms import/parse, Stage17 13/0, Stage18 8/0, Stage19 14/0 and full regression through Stage14 421/0. Shutdown cleanup was tightened for BoardView3D viewport callbacks/tweens, EventBus callables are now retained through disconnect, and the procedural audio generator is skipped in headless mode. Headless checks do not replace the final in-engine visual smoke / GL Compatibility performance acceptance, which must be run with the project renderer on a target machine.
