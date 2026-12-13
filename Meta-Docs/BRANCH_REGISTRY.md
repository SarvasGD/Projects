# Реестр веток и Pull Request

**Срез:** 14.12.2026, после интеграции Google Search AI Chat Organizer v0.6.0.  
**Репозиторий:** `SarvasGD/Projects`.  
**Каноническая ветка:** `main`.

## Текущее состояние refs

Последняя проверка GitHub branches API после merge PR #19 вернула ровно одну ветку:

| Ветка | Назначение | Статус |
|---|---|---|
| `main` | Каноническая ветка всех проектов | **active / canonical** |

Рабочих, побочных и исторических refs в репозитории после cleanup не осталось. Ветка PR #19 удалена автоматическим workflow после события merged/closed. Четыре более ранние исторические ветки Organizer удалены workflow run [#49152461098](https://github.com/SarvasGD/Projects/actions/runs/49152461098).

## Завершённые ветки Organizer

| Ветка | Последний HEAD | Результат |
|---|---|---|
| `feature/aimode-classification-prototype-v0.4.0` | `8fb24561edf80069e4efff3eaeb609c837b45fec` | Superseded, удалена workflow #49152461098 |
| `feature/google-ai-chat-organizer-prototype-gate` | `824f6ca6cd4f4a4dc88b517b41f8f73b5351520a` | Уникальный ordinary-Google-Search negative case перенесён в PR #19; ветка удалена workflow #49152461098 |
| `feature/prototype-v0.4.1-live-dom-audit` | `d0a83e8e127ca749fa6a468e794d6135775ecc1e` | Ahead=0, diff пустой; ветка удалена workflow #49152461098 |
| `probe/edit-access-check` | `32132639cea5bcaa1fa2af40eafa14b5aa03f661` | Временная probe-ветка, tree совпадал с main; удалена workflow #49152461098 |
| `organizer-ui-workflow-0.4.4` | `146a3b50b9e29fef1a55f7a9e0658c126560f1a0` | PR #19 merged; ветка автоматически удалена cleanup workflow после merge |

## Pull Requests

| PR | Проект / задача | Статус |
|---|---|---|
| [#19](https://github.com/SarvasGD/Projects/pull/19) | Google Search AI Chat Organizer v0.6.0 | **Merged 14.12.2026** · merge SHA `a15e6ab6f7594f88d4e05db06127d4afe410b11f` |
| [#15](https://github.com/SarvasGD/Projects/pull/15) | Organizer v0.4.0 | Closed without merge; superseded by PR #16 |
| [#16](https://github.com/SarvasGD/Projects/pull/16) | Organizer v0.4.1 | Merged |
| [#17](https://github.com/SarvasGD/Projects/pull/17) | Organizer v0.4.2 | Merged |
| [#18](https://github.com/SarvasGD/Projects/pull/18) | Organizer v0.4.3 | Merged |
| [#24](https://github.com/SarvasGD/Projects/pull/24) | Rival Knight Stage 2 — GDD | Merged 10.12.2026 |
| [#25](https://github.com/SarvasGD/Projects/pull/25) | Rival Knight Stage 3 — TDD | Merged 10.12.2026 |
| [#27](https://github.com/SarvasGD/Projects/pull/27) | Rival Knight Stage 4 — ТЗ | Merged 10.12.2026 |
| [#28](https://github.com/SarvasGD/Projects/pull/28) | Rival Knight — визуальная планка, ревизия 2 ГДД/ТДД/ТЗ | Merged 11.12.2026 |
| [#29](https://github.com/SarvasGD/Projects/pull/29) | Rival Knight — выдача инкрементов ТЗ-1/ТЗ-6 исполнителю | Merged 10.12.2026 |

## Решение по PR #19

Владелец прямо распорядился завершить интеграцию без ожидания независимого AI-review. PR #19 штатно merged. Независимое review submission не было; результат нельзя называть review PASS. Post-merge CI на merge commit [#49166734002](https://github.com/SarvasGD/Projects/actions/runs/49166734002) завершился success: Manifest V3, JavaScript syntax, 67/67 DOM tests и Playwright Chromium.

Это одноразовое решение для PR #19. Общий QA-процесс на будущие рискованные изменения сохраняется, пока владелец не задаст другое поручение.

## Правила предотвращения повторного накопления refs

- Для закреплённых исполнителей с write-доступом базовый режим — прямые логические коммиты в `main` внутри назначенной папки проекта, если нет специального review gate или параллельной работы.
- Для крупной изолированной итерации — одна рабочая ветка, один PR; не создавать отдельные ветки для файлов, мелких исправлений или сообщений.
- После merge head branch автоматически удаляется workflow `.github/workflows/cleanup-merged-branches.yml`.
- Orphan/superseded refs удаляются только через exact-SHA allowlist `.github/branch-cleanup.json`, с повторной проверкой SHA, защиты и открытых PR.
- Не считать ветку удалённой, пока она действительно не отсутствует в GitHub refs. В текущем срезе подтверждена только `main`.
