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
