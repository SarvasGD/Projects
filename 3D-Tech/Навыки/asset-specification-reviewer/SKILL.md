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

## Multi-view and geometry-specific review

For photographic multi-view references, additionally verify:

- Every view has its own projection/camera status and recorded crop/orientation; perspective photos are not silently treated as orthographic.
- Identity anchors map to one or more exact views. Landmark coordinates include uncertainty and are not promoted to world-space measurements without a camera/scale derivation.
- The specification defines one shared 3D object and per-view cameras, rather than five independently fitted silhouettes.
- A 3D reference has source identity, author, licence, units, coordinate frame and measured/derived provenance. Its mesh is not silently selected as the runtime asset.
- Each major manufactured plate has a plausible continuous surface representation, explicit thickness/edge treatment, openings and contacts. Intersecting primitives are not used as a substitute for a continuous visible shell.
- Geometry QA distinguishes intentional seams/overlaps from accidental coplanar faces, clashes, holes, non-manifold edges and detached components.
- High-density review and runtime geometry share the same source parameters, and the approximation error is measured against the originating surface or declared silhouette tolerance.
- Camera, geometry, decomposition, assembly and material mismatches are assigned separate root causes. A score or attractive render cannot clear a critical feature that is absent or wrong.

## Output

- Coverage and traceability summary.
- Blocking gaps and contradictions.
- Missing evidence and exact owner questions.
- Parameter/provenance errors.
- Allowed implementation freedom.
- Verification gaps.

A specification is READY_FOR_HANDS only when all critical identity and function fields are supported or explicitly resolved by the owner. Non-critical unknowns may remain if they are clearly scoped as assumptions.
