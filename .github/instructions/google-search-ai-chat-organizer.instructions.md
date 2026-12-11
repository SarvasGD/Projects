---
applyTo: "Google-Search-AI-Chat-Organizer/**"
---

# Code review guidance — Google Search AI Chat Organizer

Review the actual diff against this project's acceptance criteria and production code. Keep the scope inside Google-Search-AI-Chat-Organizer; do not propose unrelated changes to other projects in the monorepo.

## Product and data invariants

- The active extension root is Google-Search-AI-Chat-Organizer/manifest.json. It loads the root content.js only. The nested Org - Claude directory is a separate historical v0.3.0 implementation, not part of the active bundle.
- The extension organizes Google AI Mode threads. A query string, visible label, or generic clickable row is not sufficient proof of chat identity.
- Do not use title-only rebinding or the first history row as the current-chat fallback.
- The live history evidence available in the repository is: 20/20 rows had data-thread-id on a nested button inside div[role=listitem]; the outer listitem carries the full title. Do not invent further current Google selectors or claim a fixture proves a live account DOM.
- Count user messages only. Assistant responses, inline source links, citation chips, carousels, and cards must not increase user-turn count. Unknown must remain unknown, not be coerced to 0 or 1.
- Temporary Google AI Mode threads are not persistent history and must not be archived as saved chats.
- chrome.storage.local is scoped to the current browser profile. It is not a user-selected filesystem path and is not shared between Yandex Browser and Vivaldi.

## Backup and restore invariants

- The portable JSON backup includes folders, nested folder bindings, chat records, captured text indexes, counters, and UI filter preferences.
- Import validates the format/version before writing, requires explicit confirmation, and replaces the target browser's local dataset. Do not silently merge or overwrite without confirmation.
- Save and Restore are separate user actions. Each file picker must be invoked directly in response to its own click so transient user activation is not lost.
- Saving a backup must not change the working chrome.storage.local location or imply that the backup file is a shared live database.

## Review focus

Prioritize:
1. Data loss, folder-binding loss, stale/misbound chat IDs, and unsafe deletion/reconciliation.
2. Backup schema validation, malformed input, interrupted writes, and restore rollback/failure behavior.
3. Wrong current-chat selection or indexing content into another chat.
4. Message-count false positives and false negatives.
5. User-gesture/file-picker behavior, narrow sidebar layout, keyboard/accessible labels, and browser error handling.
6. Tests that assert observable behavior rather than implementation details only.

For every finding, provide severity (P0/P1/P2/P3), file and function/line, trigger scenario, user impact, and a concrete regression test or reproduction. Distinguish a confirmed bug from an unverified live-Google hypothesis. Do not label independent review as passed unless this review submission exists on the PR.


## History importer v0.5.1 review invariants

- Import is user-initiated and runs sequentially in the active Google AI Mode tab. Do not suggest private Google APIs, cookies, hidden endpoints, or background account scraping.
- Start is allowed only after a complete stable-ID history scan without ambiguous rows.
- Persist queue/cursor/processed/failed state after each step; validate Resume after reload and Retry only failed/partial IDs.
- Never click away from a non-empty composer draft. Pause before each navigation if draft input is detected.
- Virtualized rows may unmount. Do not click detached elements from snapshots; locate using aria-posinset and current connected DOM evidence.
- URL/ID may update before main content. Require the target transcript to change from the baseline fingerprint or otherwise prove the loaded stable ID before capture. Never put old transcript text under a new ID.
- Partial text/count must be explicit and retryable; do not mark as a full success when either text or user-turn count is missing.
- Do not silently drop old indexed text: the prior 100-chat rolling body cap was removed. Manifest requests unlimitedStorage, but review quota handling, disk growth, failed writes, and backups.
- Backup schema v2 includes importer progress and must remain backward-compatible with v1 backup files.
- Text content extraction currently limits one conversation to 100,000 characters; treat truncation as an explicit limitation, not full transcript guarantee.


## v0.5.1 importer hardening

- Verify run-generation invalidation after Pause/Resume/Retry; stale async work must not click or advance state.
- Verify every queue/progress and chat-body write outcome is awaited. Storage/quota failures must pause and prevent navigation/completion.
- Verify no-ID fallback requires a fresh native-row click for the exact queued stable key; fingerprint change alone is not target proof.
- Verify the 25-pass busy timeout cannot loop forever and becomes retryable.
- Verify textTruncated metadata persists through normalization and backup; truncated bodies remain partial and are not skipped as complete.
- Review failure injection tests for observable behavior and check all storage/async interleavings.

## Reconciliation sync v0.6.0 invariants

- Reconcile only Google-visible history rows using stable IDs; never infer identity or folder assignment from title alone.
- A rename/order update for the same stable ID must preserve local transcript, user-turn count and folder binding.
- Current-open-thread content mutations may update the local transcript/count; do not claim closed/unrendered chats are fetched in the background.
- Cross-tab state events are browser-profile scoped. Assess concurrent writes and stale tab behavior. A data epoch after backup Restore must replace stale state, not merge it back.
- A Google-side absence becomes pending only after a complete non-empty scan with no ambiguous rows. It is confirmed only after a second distinct complete observation and at least 2.2 seconds. Partial, empty or ambiguous scans cancel pending deletion.
- Confirmed absence is currently a soft-hide; local text/folder bindings are retained as a hidden recovery copy, and same stable-ID return reactivates it. Permanent retention/purge behavior is still unapproved in the acceptance document; do not describe it as a settled product requirement.
- Review for missed MutationObserver invalidation, scan snapshot reuse, stale async storage events, multiple tabs racing importer, and deletion false positives/negatives.
## Current-chat identity hardening (v0.6.0)

- A native history-row click is a pending identity hint, not proof the newly selected transcript is already rendered.
- Capture must wait for changed conversation content/fingerprint before storing text under a clicked stable key.
- If an unrelated SPA route change occurs without a stable identity, discard the pending key.
- If URL/DOM still reports a stale ID that conflicts with a fresh row click, do not store the stale threadId or URL in the new record. Only persist URL/threadId values that agree with the resolved stable key or existing record identity.
- Review timing races between native click, URL update, DOM replacement, scheduled capture and MutationObserver. Regressions must show the old transcript is not indexed under the next chat.