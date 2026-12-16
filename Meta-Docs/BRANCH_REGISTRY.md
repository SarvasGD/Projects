# Реестр веток и Pull Request

**Срез:** 16.12.2026. **Репозиторий:** SarvasGD/Projects.
**Важно:** это оперативный снимок, а не замена GitHub refs/compare API. SHA, ahead/behind, CI и PR state перепроверяй перед каждым merge/cleanup.

## Текущее состояние refs

Последняя проверка вернула две ветки:

| Ветка | HEAD на момент проверки | Назначение | Статус |
|---|---|---|---|
| main | Проверять live через GitHub refs перед действием | Каноническая ветка проектов | active / canonical |
| organizer-sync-convergence-0.6.1 | 02fc52976f71023d1d99019b6e130431b04dcb24 | Крупная веха Organizer v0.6.1 | active / PR #30 open; 50 ahead / 0 behind на момент среза |

## Активный PR

| PR | Проект / задача | Статус |
|---|---|---|
| [#30](https://github.com/SarvasGD/Projects/pull/30) | Organizer v0.6.1 — исправления межвкладочной синхронизации и завершение workflow-вехи | Open; branch organizer-sync-convergence-0.6.1; head 02fc529 |

Состояние GitHub API на момент проверки:
- PR #30 открыт, не merged; base `main` = `dd658616662b46c069565e155a94feb1f07a2bbd`, head = `02fc52976f71023d1d99019b6e130431b04dcb24`.
- Compare: 50 commits ahead / 0 behind; diff — 11 файлов, все в `Google-Search-AI-Chat-Organizer/`. Merge commit `02fc529...` соединяет актуальный `main` первым родителем и прежнюю ветку `e3ad5fe...` вторым; force update не применялся.
- После синхронизации `main` перед следующей интеграцией повторно проверить refs/compare: не считать этот снимок вечным.
- Последний завершённый CI до текущей синхронизации: push [#49615621640](https://github.com/SarvasGD/Projects/actions/runs/49615621640) и PR [#49615640791](https://github.com/SarvasGD/Projects/actions/runs/49615640791) — success на HEAD `e3ad5fe...` (82/82 DOM tests + Playwright Chromium). Новый PR CI на HEAD `02fc529...` запущен: [#49812541575](https://github.com/SarvasGD/Projects/actions/runs/49812541575); результат ещё не подтверждён.
- Перед интеграцией всё равно перепроверить live refs/compare/mergeability и CI: общая `main` может продвигаться параллельно с работой над проектами.
## Завершённые ветки Organizer

| Ветка | Последний HEAD | Результат |
|---|---|---|
| feature/aimode-classification-prototype-v0.4.0 | 8fb24561edf80069e4efff3eaeb609c837b45fec | Superseded, удалена workflow #49152461098 |
| feature/google-ai-chat-organizer-prototype-gate | 824f6ca6cd4f4a4dc88b517b41f8f73b5351520a | Уникальный ordinary-Google-Search negative case перенесён в PR #19; ветка удалена workflow #49152461098 |
| feature/prototype-v0.4.1-live-dom-audit | d0a83e8e127ca749fa6a468e794d6135775ecc1e | Ahead=0, diff пустой; ветка удалена workflow #49152461098 |
| probe/edit-access-check | 32132639cea5bcaa1fa2af40eafa14b5aa03f661 | Временная probe-ветка, tree совпадал с main; ветка удалена workflow #49152461098 |
| organizer-ui-workflow-0.4.4 | 146a3b50b9e29fef1a55f7a9e0658c126560f1a0 | PR #19 merged; head branch удалена cleanup workflow |

## История PR

| PR | Проект / задача | Статус |
|---|---|---|
| [#19](https://github.com/SarvasGD/Projects/pull/19) | Organizer v0.6.0 reconciliation sync | Merged 14.12.2026; merge SHA a15e6ab6f7594f88d4e05db06127d4afe410b11f |
| [#30](https://github.com/SarvasGD/Projects/pull/30) | Organizer v0.6.1 / крупная MVP-веха | Open |
| [#15](https://github.com/SarvasGD/Projects/pull/15) | Organizer v0.4.0 | Closed without merge; superseded by PR #16 |
| [#16](https://github.com/SarvasGD/Projects/pull/16) | Organizer v0.4.1 | Merged |
| [#17](https://github.com/SarvasGD/Projects/pull/17) | Organizer v0.4.2 | Merged |
| [#18](https://github.com/SarvasGD/Projects/pull/18) | Organizer v0.4.3 | Merged |
| [#24](https://github.com/SarvasGD/Projects/pull/24) | Rival Knight Stage 2 — GDD | Merged |
| [#25](https://github.com/SarvasGD/Projects/pull/25) | Rival Knight Stage 3 — TDD | Merged |
| [#27](https://github.com/SarvasGD/Projects/pull/27) | Rival Knight Stage 4 — ТЗ | Merged |
| [#28](https://github.com/SarvasGD/Projects/pull/28) | Rival Knight — визуальная планка, ревизия 2 ГДД/ТДД/ТЗ | Merged |
| [#29](https://github.com/SarvasGD/Projects/pull/29) | Rival Knight — выдача инкрементов ТЗ-1/ТЗ-6 исполнителю | Merged |

## Решение по PR #19

Владелец прямо распорядился завершить интеграцию без ожидания независимого AI-review. PR #19 merged; review submission не было и результат нельзя называть review PASS. Post-merge CI [#49166734002](https://github.com/SarvasGD/Projects/actions/runs/49166734002) завершился success: Manifest V3, JavaScript syntax, 67/67 DOM tests и Playwright Chromium.

Это разовое решение владельца для PR #19. Оно не означает, что независимое ревью было выполнено или что все будущие project gates автоматически отменены.

## Правила предотвращения накопления refs

- Для закреплённых исполнителей с write-доступом базовый режим — прямые логические коммиты в main внутри назначенной папки, если нет специального gate или параллельной работы.
- Для крупной изолированной итерации — одна рабочая ветка и один PR; не создавать отдельные ветки для файлов и мелких исправлений.
- После merge head branch автоматически удаляется workflow .github/workflows/cleanup-merged-branches.yml.
- Orphan/superseded refs удаляются только через exact-SHA allowlist .github/branch-cleanup.json с повторной проверкой SHA, защиты и open PR.
- Не считать ветку удалённой, пока она действительно не отсутствует в GitHub refs.
