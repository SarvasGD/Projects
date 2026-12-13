# Реестр веток и Pull Request

**Срез:** 14.12.2026, после merge PR #19 и открытия PR #30.  
**Репозиторий:** `SarvasGD/Projects`.  
**Каноническая ветка:** `main`. SHA и ahead/behind — динамические данные; перед каждым merge/удалением повторно проверять live refs и compare API.

## Текущее состояние refs

GitHub branches API вернул ровно две ветки:

| Ветка | HEAD | Назначение | Статус |
|---|---|---|---|
| `main` | Проверяется live перед действием | Каноническая ветка всех проектов | **active / canonical** |
| `organizer-sync-convergence-0.6.1` | `75d2c3a643c50cecba2cd83664b606f162fcc5e9` | Исправление сходимости межвкладочной синхронизации Organizer | **active / PR #30 open** |

Ветка PR #30 ответвлена от `25250a512adc976480045eaf3fcd49a1c2806b7f`; `main` с тех пор продвинулся, поэтому ветка diverged/behind и требует актуализации base перед merge. Сравнение на момент проверки показывает 12 собственных коммитов; diff включает только 8 файлов Organizer и не затрагивает Meta-Docs, ChessKeep или другие проекты. Перед интеграцией обязательно обновить base, затем повторить CI на точном HEAD. Точный ahead/behind не фиксируется как постоянная величина — его проверяют live.

## Завершённые ветки Organizer

| Ветка | Последний HEAD | Результат |
|---|---|---|
| `feature/aimode-classification-prototype-v0.4.0` | `8fb24561edf80069e4efff3eaeb609c837b45fec` | Superseded, удалена workflow #49152461098 |
| `feature/google-ai-chat-organizer-prototype-gate` | `824f6ca6cd4f4a4dc88b517b41f8f73b5351520a` | Unique ordinary-Google-Search negative case перенесён в PR #19; ветка удалена workflow #49152461098 |
| `feature/prototype-v0.4.1-live-dom-audit` | `d0a83e8e127ca749fa6a468e794d6135775ecc1e` | Ahead=0, diff пустой; ветка удалена workflow #49152461098 |
| `probe/edit-access-check` | `32132639cea5bcaa1fa2af40eafa14b5aa03f661` | Временная probe-ветка, tree совпадал с main; ветка удалена workflow #49152461098 |
| `organizer-ui-workflow-0.4.4` | `146a3b50b9e29fef1a55f7a9e0658c126560f1a0` | PR #19 merged; head branch удалена cleanup workflow |

## Pull Requests

| PR | Проект / задача | Статус |
|---|---|---|
| [#19](https://github.com/SarvasGD/Projects/pull/19) | Organizer v0.6.0 reconciliation sync | **Merged 14.12.2026** · merge SHA `a15e6ab6f7594f88d4e05db06127d4afe410b11f` |
| [#30](https://github.com/SarvasGD/Projects/pull/30) | Organizer v0.6.1 — deterministic tie-break для равных `updatedAt` при синхронизации вкладок | **Open** · HEAD `75d2c3a` · CI success (68/68 DOM + Playwright, по отчёту PR) |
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

Владелец прямо распорядился завершить интеграцию без ожидания независимого AI-review. PR #19 штатно merged. Независимое review submission не было; результат нельзя называть review PASS. Post-merge CI на merge commit [#49166734002](https://github.com/SarvasGD/Projects/actions/runs/49166734002) завершился success: Manifest V3, JavaScript syntax, 67/67 DOM tests и Playwright Chromium.

Это разовое решение для PR #19. Оно не означает, что независимое ревью выполнено или что все будущие проектные gates автоматически отменены.

## Правила предотвращения повторного накопления refs

- Для закреплённых исполнителей с write-доступом базовый режим — прямые логические коммиты в `main` внутри назначенной папки проекта, если нет специального review gate или параллельной работы.
- Для крупной изолированной итерации — одна рабочая ветка, один PR; не создавать отдельные ветки для файлов, мелких исправлений или сообщений.
- После merge head branch автоматически удаляется workflow `.github/workflows/cleanup-merged-branches.yml`.
- Orphan/superseded refs удаляются только через exact-SHA allowlist `.github/branch-cleanup.json`, с повторной проверкой SHA, защиты и открытых PR.
- Не считать ветку удалённой, пока она действительно не отсутствует в GitHub refs. На текущем срезе подтверждены `main` и одна активная ветка PR #30. Перед любым Git-действием обновляй live-состояние: этот файл — ориентир, не замена GitHub refs.
