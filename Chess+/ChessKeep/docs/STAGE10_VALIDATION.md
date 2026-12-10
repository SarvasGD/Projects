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
- Verifies five distinct final board positions for all five archetypes at every color/plateau pair (12 coverage groups).
- Builds positions for both colors at all six Golden Plateaus.
- Fills intermediate tempo limits (including sandbox limit 54) with SetupEngine-legal moves, then independently replays the generated sequence.
- Checks Recon classification/counter-family choice for a White attacker against a pre-built visible Black defender; verifies blind-mode isolation from opponent setup data.
- Exercises automatic White rollback for a mutual-check paradox.
- Loads the Hotseat scene, enables AI, completes the human White setup and verifies that the AI creates Black's setup and Phase 2 opponent controller. The current Hotseat has no Recon toggle because the defender position is generated after the human attack setup; the API supports the correct attacker-first Recon contract for Training.

## CI

Workflow: `.github/workflows/chesskeep-stage10-validation.yml` (Godot 4.7.2).

Latest CI: Godot 4.7.2, import + `--stage10-only`, **699 passed, 0 failed** ([run #48298743150](https://github.com/SarvasGD/Projects/actions/runs/48298743150)).

The full cross-stage regression suite remains reserved for major integration points and the final Stage 19 acceptance gate. The full TestRunner also includes the Stage 10 Hotseat UI smoke flow.
