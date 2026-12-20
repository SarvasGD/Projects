# Rival Knight — AI Video Production Assets

This folder is the canonical Git home for all accepted AI-video production inputs and outputs. Do not leave accepted image references, keyframes, generated clips, edit sources or exports only in chat, temporary tool storage or external links.

## Folder layout

- 00_briefs/ — approved Intent Briefs, Evidence Packs, Design Briefs and Locks.
- 01_references/identity/ — accepted character, armour, weapon, shield and arena identity references.
- 01_references/style-motion-ui/ — accepted style / quality / motion / UI references, each classified by role and source.
- 02_keyframes/ — selected start / middle / turning-point / contact / end frames, grouped by shot.
- 03_clips/ — selected generated video shots and version lineage.
- 04_edits/ — edit projects, clean HUD overlays, compositing sources and audio sync.
- 05_exports/ — approved render exports only.
- 06_logs/ — generation register, prompts, model/version, settings, costs/credits, rights and QA records.

Git tracks non-empty directories through their files; create the relevant subfolders when the first accepted asset is ready. Do not add placeholder images.

## Acceptance and storage rules

1. A generated image is not automatically an approved reference. It must pass the relevant Design Brief / Lock and be explicitly selected for production.
2. Save every accepted generated / owner-supplied reference, keyframe and clip as a real binary file in its correct folder immediately after acceptance.
3. Save a matching record: asset ID, shot/use, source or run ID, model/version, mode, prompt, parameters, date, seed when available, input refs, edit lineage, licence/terms and QA status.
4. Generic image-search results, unrelated AI "medieval knight" images and unverified Pinterest/stock images are not valid project references.
5. Rejected generations do not need to be committed as assets. Record only the failure lesson when useful; avoid cluttering Git with low-quality variants.
6. Do not store API keys, passwords, private credentials or personal data.
7. Approved footage is still fake gameplay until the same action is supported by an accepted game build. Label external-facing exports as concept / AI-generated visualisation when required.

See ../Docs/Роль-видеопродюсера.md and ../Docs/ТЗ-видеопилот-фейк-геймплей.md.
