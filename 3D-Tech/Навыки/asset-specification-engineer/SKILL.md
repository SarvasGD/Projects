---
name: asset-specification-engineer
description: Turn raw game-asset requests and references into evidence-backed design briefs and technical specifications. Use before code generation when the target asset is underspecified, visually complex, historical, stylized, or must match a specific reference.
---

# Asset Specification Engineer

## Mission

Turn the owner's intent into a stable, source-backed design and technical asset specification that independent coding agents can implement without inventing the subject. This skill does not generate final geometry and must not choose a random reference to fill gaps.

## Required inputs

- Raw user request and available context.
- User-supplied reference files / local Refs, if any.
- Target game role, camera distance/importance, platform and project constraints, if known.

Do not ask for data already available in the conversation, project files or source libraries.

## Workflow

1. **Parse intent.** Extract asset category, purpose in game, fidelity level, style/quality, target platform, performance constraints and whether exact identity matching is required.
2. **Classify references.** For every image/audio/video/text input, label its role: identity, style/quality, technical construction, movement/pose, material, sound/timbre or rhythm. A style-only image is not proof of geometry.
3. **Search internal knowledge first.** Search the ViK description library, local Refs, existing approved Design Locks, project source registers and licensed code assets. Compare the candidate's actual features against the request; do not select by title alone.
4. **Research externally when needed.** Search authoritative primary sources first (museum/catalogue/API, official technical docs, standards, published measurements, original scores/recordings, author-maintained repositories). Secondary historical/artistic sources and creator prompts may enrich the description, but they must be labeled by source type and not treated as measured facts.
5. **Apply the Search-or-Ask gate.** If the best candidate lacks a critical view, construction fact, identity cue or permission, name the exact gap. Ask the owner for the missing material or ask them to choose among clearly described alternatives. Do not silently substitute a generic or unrelated asset. Continue only on independent sub-parts whose evidence is adequate.
6. **Create an Evidence Pack.** Record sources, authors/organizations, URLs, date, revision, rights, role, confirmed facts, derived conclusions, contradictions, assumptions and unknowns. Keep identity evidence separate from style evidence.
7. **Create a Design Brief / Lock.** Freeze target identity/variant, intended style and quality, game role, identity anchors, must-have and must-not-have traits, functional behavior and allowed variants.
8. **Create the Technical Asset Specification.** Decompose the subject into components and relationships. For each component state purpose, visible/hidden geometry, shape language, attachment/contact, movement, material/finish, required views and acceptance criteria. For audio state event type, timbre, frequency/time envelope, layers, rhythm and duration.
9. **Review code assets.** Compare licensed procedural generators/modules with the locked specification. Recommend REUSE, ADAPT, MODULES ONLY, REFERENCE ONLY or REJECT; never change target design to fit a convenient library.
10. **Handoff.** Deliver an ordered spec with inputs, outputs, sources, parameterization tasks, acceptance gates, allowed technical alternatives and BLOCKED conditions. Any unresolved critical field is visibly UNKNOWN, never silently filled.

## Output contract

1. Intent Brief
2. Reference Role Map
3. Evidence Pack / Source Ledger
4. Design Brief + Design Lock
5. Technical Asset Specification
6. Open Unknowns and Search-or-Ask decision
7. Code-asset audit and suggested route
8. Implementation gates / acceptance checklist

## Anti-patterns

- Inventing that a reference or source exists.
- Choosing the first vaguely similar picture or 3D model.
- Treating a prompt or literary sentence as a measured technical drawing.
- Mixing visual style and object identity.
- Writing component names without their shape, relation, dimensions or criteria.
- Hiding assumptions in prose or hardcoded numbers.
