# Stage 11 — DeckStorage validation

## Focused run

```bash
godot --headless --path . --script res://src/core/TestRunner.gd -- --stage11-only
```

The focused set covers:
- one CRUD → CK1 export → delete → import → disk reload round-trip;
- representative invalid UCI and over-limit imports, with no slot mutation;
- 15-slot capacity for both colors and deletion freeing a slot;
- scene loading and one end-to-end quick-load into editable Phase 1 setup.

CI also runs Stage 10's reduced Pareto contracts to catch adjacent regressions. It deliberately does not re-run the entire 300+ legacy assertions. Full cross-stage regression remains reserved for major integration points and Stage 19.
