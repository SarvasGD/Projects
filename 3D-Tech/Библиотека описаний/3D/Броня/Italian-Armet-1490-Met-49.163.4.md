# Italian Armet, ca. 1490 — The Met 49.163.4

**ID:** 3d.armor.italian-armet.1490.met-49-163-4  
**Category:** 3D / historical armor / helmet  
**Status:** RESEARCHED  
**Reference scope:** конкретный сохранившийся музейный предмет; не реконструкция полного первоначального комплекта доспехов.  
**Last evidence review:** 2026-12-21

## Primary source and subject identity

[The Metropolitan Museum of Art — object 49.163.4](https://www.metmuseum.org/art/collection/search/24810)

Museum facts: Italian, ca. 1490; steel; height 270 mm, width 216 mm, depth 316 mm; mass 3217 g. The Met marks the images Public Domain and states that Open Access images are available for unrestricted commercial and noncommercial use.

Use the measured mass only as a reference property. It does not determine wall thickness, material distribution or internal construction.

## Reference views

| ID | View | IIIF source | Main evidence |
|---|---|---|---|
| V1 | Three-quarter front | [image 1522016](https://collectionapi.metmuseum.org/api/collection/v1/iiif/24810/1522016/main-image) | Overall volume, bowl, brow reinforce, visor, cheekpiece relation |
| V2 | Front | [image 1522012](https://collectionapi.metmuseum.org/api/collection/v1/iiif/24810/1522012/main-image) | Face opening, comb, visor front, visible asymmetry |
| V3 | Left profile — visor points image-left; no right-side ventilation visible | [image 1522013](https://collectionapi.metmuseum.org/api/collection/v1/iiif/24810/1522013/main-image) | Left-side profile, bowl, visor projection, pivot area, cheekpiece |
| V4 | Rear | [image 1522014](https://collectionapi.metmuseum.org/api/collection/v1/iiif/24810/1522014/main-image) | Rear bowl, comb, rondel/stem |
| V5 | Right profile — visor points image-right; right-side ventilation visible | [image 1522015](https://collectionapi.metmuseum.org/api/collection/v1/iiif/24810/1522015/main-image) | Anatomical right-side profile, ventilated visor, pivot, cheekpiece and rear fittings |

These are photographic views, not confirmed orthographic drawings. Do not convert pixels directly to millimetres. Use one shared 3D parameter model and a separately recorded camera for each photograph.

**Repository asset status:** the five source URLs and rights are recorded, but the original JPEG bytes are not yet committed under this card. The Evidence Pack is therefore not yet fully portable. Do not pretend that linked remote images are local reference files. Before handoff, save the original images in a dedicated subfolder beside this card, and record each IIIF image ID, source URL, retrieval date, original dimensions and SHA-256. Do not place the source photos in runtime.

## Provenance nuance

The Met catalogue classifies the object as Italian, ca. 1490. The museum notes that this right-side ventilation pattern is unusual for Italian armets and also occurs on armets believed to be Flemish and on English examples. For the group of armets with this pattern, the museum does not resolve whether they were made in Italy for export or locally in England/Flanders after Italian models. This is a provenance caveat, not grounds to override the catalogue classification of this specific object. The Met explains that the more exposed left side usually bore the brunt of blows and was therefore not weakened by ventilation holes. Preserve the right-side-only pattern exactly.

## Museum-confirmed construction and state

- Large cheekpieces are hinged to the base of the bowl just above the ears and close together in front of the chin.
- The opening between the bowl rim and the cheekpieces is closed by a short, pointed visor on pivots at both sides.
- The visor is not latched to the cheekpieces; The Met says it was held down by its own weight.
- The right side of the visor has a slot and ventilation holes. The left side must not receive mirrored ventilation.
- A large cusped brow reinforce is riveted to the bowl. Its lower edges turn outward over the cheekpiece hinges and its front edge turns outward over the eyes; it covers more than half the skull.
- A keyhole-shaped slot at the top of the comb held a support for a crest. The crest itself is not part of the surviving object.
- The rear rondel and stem are restorations. Keep them to reproduce the present museum object, but identify them as restored.
- Mail fringe and a separate bevor/wrapper probably belonged to the original equipment but are absent from this surviving object. Do not add them to this model.

## Identity and evidence matrix

| ID | Identity anchor / fact | Primary views | Cross-check | Evidence state |
|---|---|---|---|---|
| A01 | Compact rounded bowl and pronounced central comb | V2, V4 | V1, V3, V5 | FACT; exact surface still to be parameterized |
| A02 | Keyhole-shaped crest-support slot; no crest | V3, V5 and museum text | V1/V4 where visible | FACT; exact dimensions UNKNOWN |
| A03 | Large cusped brow reinforce with turned edges | V3, V5 | V1, V2 | FACT; edge curvature needs multi-view fit |
| A04 | Large inverted semicircular face opening | V2 | V1, V3, V5 | FACT; boundary coordinates not measured |
| A05 | Short pointed visor and two side pivots | V3, V5 | V1, V2 | FACT; pivot axes/coordinates UNKNOWN |
| A06 | Two large hinged cheekpieces close at chin | V2, V3, V5 | V1 | FACT; overlap and thickness UNKNOWN |
| A07 | Visor rests closed by gravity; no cheekpiece latch | Museum text | Side views | FACT; exact hinge mechanics still to be resolved |
| A08 | Ventilation on right side of visor only | Museum text, V2 and the relevant side view | Opposite side view | FACT; anatomical camera orientation must be explicitly mapped |
| A09 | Lifting peg and real hinge hardware | V2, V3, V5 | V1 | FACT; exact sizes UNKNOWN |
| A10 | Rear rondel and stem are restored details | V4 | V3, V5 | FACT; geometry size UNKNOWN |

Orientation is now resolved visually: V3 is the helmet's left profile (visor points left in the photograph); V5 is the helmet's right profile (visor points right and the ventilation holes are visible). In V2, the right-side ventilation appears on image-left from the viewer's frontal viewpoint. Do not mirror this side assignment. The museum stand/support visible below or behind the helmet in several images is background and must not enter the model.

## Coordinate frame and parameter provenance

Project decision (not a museum fact): Y up, Z forward, X right; origin at the centre of the lower rim.

| Parameter | Value | Type | Source / method | Remaining uncertainty |
|---|---:|---|---|---|
| overall_height | 270 mm | MEASURED | The Met | Published object dimension |
| overall_width | 216 mm | MEASURED | The Met | Published object dimension |
| overall_depth | 316 mm | MEASURED | The Met | Published object dimension |
| overall_mass | 3217 g | MEASURED | The Met | Reference property; not a thickness estimate |
| bowl_profile | not set | UNKNOWN | Fit to calibrated source views or a validated 3D reference | Per-view camera solution required |
| comb curve / section | not set | UNKNOWN | Landmarks across V2–V5 | Exact curve not published |
| brow boundary / turned edge | not set | UNKNOWN | V1–V3 and V5 | Camera and edge-fit residual required |
| face opening contour | not set | UNKNOWN | V2 plus side/three-quarter cross-checks | Exact boundary not measured |
| visor pivots / axes | not set | UNKNOWN | V3/V5 cross-checked against V2 | Mechanical centre and axis not published |
| plate wall thickness | not published | UNKNOWN | Separate historical/engineering evidence or explicit assumption | Must not be presented as a museum measurement |
| rear rondel / stem sizes | not published | UNKNOWN | V4 and side-view measurement | Restored detail |

For every future numeric parameter, record MEASURED / DERIVED / ASSUMED / UNKNOWN, unit, source, derivation, uncertainty/tolerance and linked acceptance criterion. Global dimensions alone do not identify component-level geometry.

## Verified visual orientation notes (live image review, 2026-12-21)

- V1 is a three-quarter frontal photograph.
- V2 is the frontal view. The ventilation group appears on image-left, which corresponds to the helmet's anatomical right.
- V3 is the helmet's anatomical left profile: the visor points toward image-left and the right-side vent group is not visible.
- V4 is the rear view; the restored rear rondel and stem are visible.
- V5 is the helmet's anatomical right profile: the visor points toward image-right and its right-side ventilation is visible.
- The display stand/support visible under or behind the object is photographic background, not part of the asset. It must be excluded from masks and geometry.

This resolves the former V3/V5 side ambiguity, but does not yet produce measured pixel landmarks or camera calibration.

## Camera and landmark calibration procedure

1. Preserve each original image and record pixel dimensions, crop/orientation and camera status: ORTHOGRAPHIC / PERSPECTIVE / ESTIMATED / UNKNOWN.
2. Record normalized image coordinates (u,v), visibility and uncertainty for stable landmarks: comb tip/base, bowl rim, front/rear bowl boundary, brow edges, visor tip, pivots, cheekpiece lower edges, lower rim and rondel.
3. Estimate a separate camera pose/intrinsics for each view and assess its residual. Keep the 3D model shared across all views.
4. Use overall dimensions as scale constraints only after camera/geometry fitting. If the camera solution is unstable, retain qualitative silhouette constraints and mark exact 3D coordinates UNKNOWN/ASSUMED.
5. Do not fit five separate 3D objects independently to five images. Do not retune camera framing on each iteration to hide geometry regressions.

Visual hull is not a direct shortcut for these product photos: it requires coherent silhouettes and known/estimated cameras. The current views are not a calibrated set of orthographic binary silhouettes. Reflective steel and a small set of viewpoints also limit straightforward photogrammetry.

## Technical asset specification

- Bowl/skull: continuous curved shell built from measured sections, loft or patch surfaces; not a stack of intersecting primitives.
- Comb: continuous ridge with the keyhole slot.
- Brow reinforce: independent formed plate with actual turned edges, overlap and thickness.
- Visor: separate pointed shell, actual right-side ventilation cuts, lifting peg and two pivots.
- Cheekpieces L/R: independent shells with real thickness and declared contacts/overlaps.
- Hinges/pivots, rear rondel and stem: named components with a shared datum and explicit attachment axes.
- Select mathematical representation per component: loft/patch surface, profile, sweep, extrusion or Boolean cut. Use primitives only where the actual part is primitive.
- Unknown plate thickness and mechanical dimensions remain explicit parameters, not invented museum facts.
- Build high-density reference geometry and runtime geometry from the same parameter source; assess chord error, normals/angle error and silhouette deviation rather than copying another project's triangle budget.
- Use real holes and cuts where openings are visible; do not overlay dark planes on a solid plate.
- Runtime model and materials are generated by code. DCC/GLB references may be studied but not imported as final runtime geometry.

## Additional 3D-reference search (2026-12-21)

- **The Met 3D scans:** The Met announced on 2026-02-26 that more than 100 high-resolution 3D scans were being published on collection pages, with most available for download under Open Access/CC0. The current 49.163.4 page exposes the five photographs but no confirmed 3D-viewer/download entry. Exact scan availability for this object remains UNKNOWN; check the object page again before treating 3D geometry as absent.
- **Sketchfab — Black Medieval Knight Helmet (Armet), Murky_Order:** late-15th-century generic armet, 2.2k triangles, black iron with gold decoration, CC BY. Not the museum subject and clearly too low-detail/stylized to drive identity; at most a low-confidence construction analogy. [Model page](https://sketchfab.com/3d-models/black-medieval-knight-helmet-armet-6ed12c1548e04bbe97d08483e54d285d).
- **Sketchfab — Armet, Björn / RamihrdusModels:** 191k triangles, CC BY-NC-ND, generic armet. Not the museum subject; NC-ND is not a suitable source for commercial adaptation or derivative production. [Model page](https://sketchfab.com/3d-models/armet-e45d96977e1143968e57a9228eea80e0).

These sources do not replace the identity reference. They do not change the code-native runtime constraint.

## External method candidates — not yet adopted

- **threejs-object-sculptor** (ISC): useful multi-view evidence review, identity anchors, per-view cameras and mismatch routing. PILOT candidate.
- **threejs-procedural-geometry** (MIT): polygon-first surface operations and a reusable geometry-quality kit with topology, coplanar and clash audits. MODULES ONLY / PILOT; not yet tested inside ViK.
- **YINTAI / ForgeAX case study** (published 2026-11-23): reference for one-source high/low-poly generation, NURBS/loft patch surfaces and chord-error heat maps. Method reference only; not a ready armet asset or verified reusable code.
- **Paprika3D MCP** (Apache-2.0 tool; individual library models CC BY/CC0): optional asset/reference search and model inspection. Its published helmet examples are GLB outputs; any picked mesh remains reference-only for ViK. The model_run output is also documented as GLB, so preserve and audit the generator source separately before considering a code-native integration.

## Acquiring original source files

A small standard-library downloader has been added: [fetch_met_references.py](Italian-Armet-1490-Met-49.163.4/fetch_met_references.py). It downloads the five official IIIF JPEG endpoints, validates JPEG headers, records pixel dimensions, bytes, HTTP status, source URL and SHA-256 in `refs/manifest.json`. It never places source images in runtime. The script's Python syntax/CLI shape was checked, but live download could not be completed in the current execution environment because its outbound DNS/network access to the museum host is unavailable. Therefore no original image binaries or hashes are claimed as committed.

## Acceptance and unresolved state

For each identity anchor, keep a fixed camera, comparison image, PASS/FAIL/NOT_VERIFIED, defect cause and next correction. A global resemblance score cannot compensate for a missing identity anchor or a geometry defect.

**Current status:** RESEARCHED, not DESIGN_LOCKED / READY_FOR_CODE / TARGET_MET. The five original image binaries are not yet in the repository; a reproducible download tool is committed. Visual orientation is reviewed, but camera calibration, pixel landmark measurements, component parameters and the code-native model remain to be produced and verified.

## Source ledger

| Source | Role | Rights / status | Notes |
|---|---|---|---|
| [The Met object page](https://www.metmuseum.org/art/collection/search/24810) | Primary object identity and curatorial description | Images marked Public Domain / Open Access | Check rights again before redistribution |
| V1–V5 IIIF endpoints above | Primary visual references | Public Domain per object page | Preserve original files and hashes before executor handoff |
| [Paprika3D helmet catalogue](https://paprika3d.com/docs/models/helmets) | Secondary search index for possible 3D references | Individual CC BY/CC0 model terms | GLB is reference-only, not ViK runtime |
| [ForgeAX YINTAI making-of](https://forgeax.github.io/blog/yintai-making-of.html) | Method reference for code-native high-/low-poly surfaces | No reusable source code/license confirmed | Do not assume the engine or code is available |
