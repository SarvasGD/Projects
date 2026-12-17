# AI Content Editing Protocol

## Purpose

Use this protocol when editing CVs, portfolios, project descriptions, case studies, product copy, tables, cards or any content rendered through an existing interface.

The goal is to preserve the established semantic and visual pattern rather than produce a generic rewrite.

## Mandatory preflight

1. Read the current source of truth and relevant project instructions.
2. Identify the exact target component and where its content is rendered.
3. Inspect at least two or three successful entries in the same component. Prefer the closest semantic examples, not merely the nearest rows.
4. Inspect the renderer and CSS classes that transform source data into the visible output. Markdown/source structure alone is not sufficient.
5. Separate confirmed source facts, owner decisions, recommendations and hypotheses. Do not invent metrics, capabilities, maturity or user groups.

## Extract the pattern before rewriting

Record the pattern as a small schema:

- **Lead / thesis:** what was created, improved or delivered; active verb + object + colon where that matches the established examples.
- **Subordinate details:** usually 1–3 short bullets, each adding a distinct, verifiable detail. They should not repeat the lead or each other.
- **Visual hierarchy:** which line is bold, which lines are muted, and how spacing/alignment work.
- **Short preview:** whether a card, list or summary consumes only the lead line while the detailed view keeps the bullets.
- **Exclusions:** operational requirements, implementation trivia and caveats that are not outcomes.

Do not collapse a proven thesis-plus-bullets pattern into one sentence merely to make the content shorter. Concision means removing repetition and low-value detail while preserving the hierarchy.

## SARVAS CV reference pattern

The final result cell uses:

1. One short, action-led lead ending with a colon. It is rendered in bold (class rl-compact.res-b).
2. One to three subordinate bullet lines with concrete delivered features/results. They are rendered in muted regular text (class rl-li).
3. The gallery-card excerpt takes only the lead line through the cardResult() helper; the full table keeps the supporting details.

Therefore:
- Keep the lead self-contained and useful as a card excerpt.
- Use bullets to prove and expand the lead.
- Do not put an API-key requirement, installation instruction or launch procedure into the result cell.
- Keep the same structure in RU and EN while translating meaning, not word order mechanically.
- For a closed/private project, use one neutral lead and do not expose confidential details.

## Terminology and acronyms

- Do not use an acronym as the only explanation of a product or feature.
- On first use, expand it and explain its meaning in plain language; if the full term is still specialist, add a user-facing description.
- Prefer the user's actual product behavior over a generic category label.
- If the project source does not establish what a feature does, ask one focused question instead of inventing details.

## Implementation rules

- Change content in the canonical data file when the renderer already supports the required hierarchy.
- Do not modify font families, weights, spacing, column widths or component CSS to compensate for incorrectly structured content.
- Reuse the shared renderer for all data collections. Avoid separate templates or special cases unless a demonstrated product requirement exists.
- Keep a source-to-render mapping: lead, details, status, links and preview should have clear responsibilities.
- Do not turn operational requirements into portfolio achievements.
- Do not remove verified detail merely to reduce height; shorten repetition first.

## Verification

Before declaring completion:

1. Compare the edited entry side-by-side with the chosen reference examples.
2. Confirm the number and order of fields/columns and the expected hierarchy in source data.
3. Check RU and EN separately.
4. Check the detailed view and any shortened preview/card.
5. Check long and short representative entries; ensure no clipping, overflow or layout-specific regression.
6. Inspect the diff and update the project README, state, roadmap, QA checklist and artifact registry where affected.
7. Distinguish source-level checks, automated browser tests, live-page visual acceptance and owner acceptance.

## Presentation and publication integrity

- Display order, visual prominence and product priority are separate properties. Do not infer one from another unless the owner or canonical source explicitly defines that relationship.
- Generated mockups, concept images and exploratory layouts are research artifacts, not approved product design until explicitly accepted.
- Before public release of portfolio or project content, check source accuracy, rights/permissions and privacy. Do not expose user account data, private histories, credentials, API keys or unrelated personal details.
- Correct source data does not by itself prove correct rendering; verify the actual UI and representative edge cases.

## Failure patterns to reject

- Replacing thesis + bullets with a single flat sentence.
- Making all lines visually equal when the design has a clear hierarchy.
- Repeating the lead in the bullets.
- Writing one long paragraph where examples use compact semantic blocks.
- Adding technical setup requirements as “results”.
- Expanding or changing CSS before checking whether the data shape already drives the desired style.
- Claiming that content is “in the same style” without comparing it to concrete source examples.
