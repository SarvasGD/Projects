# Claude Code instructions — Google Search AI Chat Organizer

These instructions apply only to this directory and its descendants. The repository is a monorepo; do not make changes outside this project unless a task explicitly authorizes it.

## Current review / development priorities

Read these files before reviewing or changing the project:
1. `README.md`
2. `Документация/Функциональная дорожная карта продукта.md`
3. `Документация/Архитектура-данных-и-автоматической-синхронизации.md`
4. `Документация/План-реализации-и-контрольные-вехи.md`
5. `Документация/Регламент-разработки-и-межнейросетевого-QA.md`
6. `Meta/Наработки-диалога.md`

The active extension root is this directory: its root `manifest.json` loads only the root `content.js`. The nested `Org - Claude/` folder is an archived v0.3.0 implementation, not part of the current bundle.

## Product/data invariants

- Stable thread identity is mandatory. A title, generic clickable row or q-only search URL does not prove a conversation.
- Never fall back to the first sidebar row when resolving the current chat.
- Count user messages only. Assistant responses, citations, cards, carousels and inline source links are not user turns. Unknown remains unknown.
- Temporary Google AI Mode threads are not persistent history and must not be archived.
- The active Google history DOM is unstable. Fixtures are not proof of live DOM selectors; distinguish confirmed live evidence from hypotheses.
- `chrome.storage.local` is browser-profile scoped. It is not a user-selected filesystem path and it is not automatically shared by Yandex Browser and Vivaldi.

## Importer invariants (v0.5.1)

- Import is explicitly user-initiated, sequential and operates through the currently open Google AI Mode tab.
- No private Google APIs, cookies, hidden endpoints or background scraping.
- Start only after a complete stable-ID history scan without ambiguous rows.
- Persist queue/cursor/processed/failed state after each step; retry only failed/partial records.
- Protect unsent composer drafts: never navigate away from a non-empty user input.
- Virtualized rows may unmount. Never click stale/detached DOM references; reacquire a connected row or locate by aria-posinset and current geometry.
- A changed URL alone is not proof that the new transcript has loaded. Compare pre/post content fingerprints and confirm the target before indexing.
- Never assign the previous conversation text to a new chat ID.
- Partial text or unknown count is not full success; preserve and expose it for Retry.
- Backup v2 includes importer progress and remains backward-compatible with v1. When restoring in another profile, preserve the cursor but reset transient route/fingerprint state and pause until the target is revalidated.
- One session index is limited to 100,000 characters; do not describe the archive as a guaranteed full transcript if content was truncated or not exposed by Google.

## Review and change workflow

- For an independent PR review, default to READ-ONLY: inspect the PR diff, surrounding code, tests, docs and CI; do not edit files or push commits unless explicitly tasked.
- Findings must be evidence-based and classified P0/P1/P2/P3. Include file/function/line, trigger/reproduction, impact, and a suggested regression test or correction.
- Check data loss, identity misbinding, SPA races, virtualized history, persistence/resume/retry, quota/storage errors, backup restore and folder bindings.
- Verify that docs and test counts match the latest commit.
- Do not claim independent review passed without an actual review result/submission.
- Do not declare a live Google or Vivaldi behavior proven by jsdom/Playwright fixtures alone.
- Before any implementation changes, present a plan and keep changes scoped to this project. After implementation run `npm test`, `npm run test:browser`, and the repository CI workflow.

## Commands

- `npm test`
- `npm run test:browser`
- `npm run test:all`


## v0.5.1 hardening invariants

- A generation token invalidates stale async work immediately when Pause is clicked. Re-check the generation after awaits and before native click, capture, cursor update and rescheduling.
- A failed storage write is not a successful step. Stop the queue, pause with storage-error, and do not navigate or mark the item complete until both chat data and importer progress are persisted.
- If Google omits a route/content ID, a changed transcript fingerprint alone is insufficient: require fresh evidence from a native row click for the same queued stable ID.
- Bound busy/loading checks; a page that never settles must fail/retry instead of looping indefinitely.
- Carry textTruncated metadata across storage, migration and backups. Never call a body at the 100,000-character extraction limit complete if it was truncated.
- Review the new regressions for Pause races, quota/write failure, and transcript truncation, not just the earlier v0.5.0 importer tests.

## Reconciliation sync invariants (v0.6.0 candidate)

- Reconcile visible Google history on stable ID only. Add creates a record; rename/order update mutates same record; keep folder membership, transcript and count.
- Update active-thread transcript/count from visible DOM mutations and schedule refresh when the tab regains focus/visibility. Do not claim background fetching of closed sessions.
- Cross-tab state is scoped to the current browser profile. Inspect storage.onChanged merge races and data-epoch replacement after Restore.
- Google Delete must never physically erase local text/folder binding on one missing row. Use pending state only after a complete non-empty zero-unknown scan; require a second distinct complete observation and >=2.2 sec. Partial/empty/ambiguous scans cancel pending. Soft-hide and reactivation on same ID are current interim semantics.
- Local text retention after Google Delete remains pending user approval in acceptance criteria. No permanent retention or purge UI is approved yet; treat soft-hide as reversible non-destructive fallback.
- Review exact scan observation IDs, timer scheduling, MutationObserver snapshot invalidation, multi-tab concurrent edits and hidden-archive backup/migration behavior.
## Current-chat identity hardening (v0.6.0)

- A native row click only establishes pending selection; it must not relabel an already rendered previous transcript.
- Require changed conversation content/fingerprint before capture under the clicked stable ID.
- Clear pending identity after an unrelated SPA route change without a stable ID.
- If current URL/content DOM still exposes an old ID conflicting with the clicked row, do not copy old threadId/URL into the new record. Persist only URL/threadId metadata matching the resolved stable key.
- Review races between click event, route update, transcript mutation and delayed capture; ensure old content can never be stored under the next chat.