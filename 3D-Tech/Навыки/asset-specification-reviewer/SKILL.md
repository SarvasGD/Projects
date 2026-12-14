---
name: asset-specification-reviewer
description: Check a game-asset technical specification before implementation and verify that the implemented result traces back to its requirements, sources and parameter values.
---

# Asset Specification Reviewer

## Mission

Prevent information loss between raw intent, evidence, design brief, technical specification, parameters and code. This is a specification audit, not a substitute for runtime QA or owner approval.

## Review sequence

1. Read the current Intent Brief, Evidence Pack, Design Lock, Technical Asset Specification and Parameter Specification.
2. Check that the selected identity is unambiguous. Confirm that style references have not silently become identity references.
3. Check all critical features against their evidence. Every feature must be FACT, INFERENCE, DESIGN DECISION, ASSUMPTION or UNKNOWN.
4. Check every critical numeric parameter for value/status, unit, coordinate frame, source, derivation method, uncertainty and linked criterion.
5. Check that UNKNOWN fields affecting identity or function are routed through Search-or-Ask. A missing critical fact must not be hidden as an assumption.
6. Check that code-asset reuse decisions include source commit, license, dependencies and component-level fit.
7. Check completeness by domain:
   - 3D: silhouette, component hierarchy, thickness, contacts, symmetry/asymmetry, pivots, camera views.
   - 2D/2.5D: layers, pivots, depth, deformation, occlusion and camera.
   - Animation: rig hierarchy, timing, interpolation, constraints and loop conditions.
   - Audio/music: event role, timbre, envelope, timing, pitch/rhythm, layers, mixing and rights.
8. Create a traceability matrix: requirement → evidence → spec element → parameter → code component → acceptance proof.
9. Return findings as BLOCKING / IMPORTANT / MINOR. Do not rewrite product decisions without authority. Give the Brain a concise, prioritized correction list.
10. Re-check the revised version and state what remains unverified.

## Output

- Coverage and traceability summary.
- Blocking gaps and contradictions.
- Missing evidence and exact owner questions.
- Parameter/provenance errors.
- Allowed implementation freedom.
- Verification gaps.

A specification is READY_FOR_HANDS only when all critical identity and function fields are supported or explicitly resolved by the owner. Non-critical unknowns may remain if they are clearly scoped as assumptions.
