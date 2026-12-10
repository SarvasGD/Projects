# Stage 11 — DeckStorage validation

## Focused run

```bash
godot --headless --path . --script res://src/core/TestRunner.gd -- --stage11-only
```

The focused set covers:
- one CRUD → CK1 export → delete → import → disk reload round-trip;
- damaged library file: no partial list exposure and no overwriting the corrupt file;
- representative invalid UCI and over-limit imports, with no slot mutation;
- 15-slot capacity for both colors and deletion freeing a slot;
- scene loading and one end-to-end quick-load into editable Phase 1 setup.

CI also runs Stage 10's reduced Pareto contracts to catch adjacent regressions. It deliberately does not re-run the entire legacy suite. Latest CI: Godot 4.7.2 import, reduced Stage 10 contracts and Stage 11 focused tests all passed on the current PR head ([run #48311974806](https://github.com/SarvasGD/Projects/actions/runs/48311974806)); no parser, runtime or test errors were reported. Outcomes are aggregated by contract; assertion counts are not a quality target. Full cross-stage regression remains reserved for major integration points and Stage 19.
