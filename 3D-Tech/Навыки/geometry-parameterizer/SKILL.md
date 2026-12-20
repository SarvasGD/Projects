---
name: geometry-parameterizer
description: Convert an approved game-asset technical specification and evidence pack into a traceable parametric geometry, coordinate, animation or audio specification before code implementation.
---

# Geometry Parameterizer

## Mission

Bridge the gap between a technical description and executable code. Define the parameter model and record how each value is obtained. Never invent dimensions to make a mesh easy to build.

## Workflow

1. Read the current Design Lock, Technical Asset Specification and Evidence Pack. If they conflict, return the conflict to the Asset Specification Engineer.
2. Define coordinate frame, origin, handedness, forward/up axes, units, scale source and local frames for articulated components.
3. Decompose each component into an appropriate mathematical representation: profile/revolve, spline/loft, sweep, contour/extrusion, parametric surface, Boolean feature, hierarchy of parts, rig, 2D vector layer or audio event graph.
4. Create a parameter inventory. Each value carries:
   - stable name and component;
   - value or expression;
   - unit and coordinate frame;
   - type: MEASURED, DERIVED, ASSUMED or UNKNOWN;
   - source URL/file/object/view and retrieval date;
   - extraction or derivation method;
   - tolerance / uncertainty / confidence;
   - linked acceptance criterion.
5. Extract/compute values using the method in the specification. Calibrate image measurements using known dimensions. Distinguish perspective photographs from orthographic drawings. Do not infer hidden dimensions as measured.
6. For geometry arrays, store source coordinates and transformed coordinates separately. Preserve metadata to reproduce the conversion.
7. For 2D/2.5D, describe control points, layers, pivots, order, depth, camera and deformation limits. For animation, describe pivot hierarchy, event timing, interpolation and constraints. For audio, describe event sequence, oscillator/sample source rights, pitch/frequency, envelope, modulation and mix level.
8. Run consistency checks: units, signs, symmetry/asymmetry, bounds, collisions, attachment locations and dimensions against source data. Send contradictions to Brain before code.
9. Hand off a versioned Parameter Specification. Hands may implement only values approved by the Brain or clearly declared assumptions allowed by Design Lock.

## Multi-view photographic references

For a complex object reconstructed from several product photographs:

1. Treat each photo as its own camera observation, not as an orthographic drawing by default. Record original resolution, crop/orientation, target bounds and camera status: ORTHOGRAPHIC / PERSPECTIVE / ESTIMATED / UNKNOWN.
2. Build a stable landmark table. Store normalized image coordinates (u,v), visibility and uncertainty per view; use named anchors that can be recognized across views (silhouette extrema, seams, pivots, openings, attachment points).
3. Estimate a separate camera pose/intrinsics for each view and record the fit residual. Keep one shared 3D parameter model; never independently fit a different object to each photo.
4. Use known overall dimensions as scale constraints only after camera/geometry fitting. A published bounding dimension does not justify a direct pixel-to-millimetre conversion in a perspective image.
5. If the camera solution is unstable, keep the visible contour as qualitative evidence and mark exact 3D coordinates UNKNOWN or ASSUMED. Do not silently promote visual guesses to MEASURED values.
6. If a 3D reference is used, preserve its source URL, author, licence, file hash, units, coordinate frame and transformation. Measurements extracted from it are DERIVED from that reference; the imported mesh remains reference-only unless the owner explicitly changes the ViK code-native rule.
7. Visual-hull methods require coherent silhouettes and known/estimated cameras. Do not apply them directly to uncalibrated perspective photographs. Reflective surfaces and sparse views can make photogrammetry underconstrained.
8. For curved manufactured parts, consider section lofts or patch surfaces. Generate dense review geometry and runtime geometry from the same parameter source; assess chord deviation, normal/angle error and silhouette deviation. Do not copy another project's triangle count or tolerance without relating it to this asset's scale and visible error budget.

## Output

- Coordinate frame and units.
- Component/feature table.
- Parameter table with provenance.
- Derived formulas and calibration method.
- Known unknowns and explicit assumptions.
- Links from parameters to acceptance gates.
