# Stage 10 — Validation

## Focused Godot run

Run from the ChessKeep project root:

```bash
godot --headless --path . --script res://src/core/TestRunner.gd -- --stage10-only
```

The `--stage10-only` mode avoids re-running the complete cross-stage suite on every Phase 1 bot iteration.

## Coverage

- Parses and validates `data/bot_presets.json` schema, ruleset, six Golden Plateaus, five required archetypes, family mapping, unique IDs and sequence metadata.
- Replays all 60 White/Black preset sequences through `SetupEngine.load_from_uci()`; verifies exact tempo counts and rook retreats for Porous Artillery.
- Builds positions for both colors at all six Golden Plateaus.
- Fills intermediate tempo limits (including sandbox limit 54) with SetupEngine-legal moves, then independently replays the generated sequence.
- Checks Recon classification/counter-family choice and blind-mode isolation from opponent setup data.
- Exercises automatic White rollback for a mutual-check paradox.
- Loads the Hotseat scene, enables AI, completes the human White setup and verifies that the AI creates Black's setup and Phase 2 opponent controller.

## CI

Workflow: `.github/workflows/chesskeep-stage10-validation.yml` (Godot 4.7.2).

The full cross-stage regression suite remains reserved for major integration points and the final Stage 19 acceptance gate.
