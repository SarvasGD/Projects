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

## Output

- Coordinate frame and units.
- Component/feature table.
- Parameter table with provenance.
- Derived formulas and calibration method.
- Known unknowns and explicit assumptions.
- Links from parameters to acceptance gates.
