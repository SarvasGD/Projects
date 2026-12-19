# Реестр веток и Pull Request

**Срез:** 20.12.2026. **Репозиторий:** SarvasGD/Projects.  
Это оперативная сводка; перед merge/cleanup всегда проверяй live GitHub refs, compare, PR и CI.

## Текущее состояние refs

Последняя фактическая проверка вернула три ветки. Main SHA намеренно перепроверяется live, а не считается постоянным значением в этом файле.

| Ветка | HEAD на последнюю проверку | Назначение | Статус |
|---|---|---|---|
| main | `47f23ce8960e2e42e3406ec45638d4268a2e3e0c` (20.12.2026) | Основная интеграционная ветка рабочего пространства | active / canonical |
| organizer-sync-convergence-0.6.1 | `02fc52976f71023d1d99019b6e130431b04dcb24` | Organizer v0.6.1, PR #30 | active / PR open / diverged: 50 ahead, 46 behind |
| docs/chesskeep-docs-consolidation-2026-12-16 | `702d9b11ea38645c9dd9cad4548bd050e42f4d51` | Консолидация документов ChessKeep, PR #31 | active / PR open / diverged: 1 ahead, 45 behind |

## Активные Pull Request

| PR | Проект / задача | Live-состояние | Что требуется дальше |
|---|---|---|---|
| [#30](https://github.com/SarvasGD/Projects/pull/30) | Organizer v0.6.1 — крупная функциональная/MVP-веха | Open; head `02fc529`; compare с main `47f23ce`: diverged, 50 ahead / 46 behind; GitHub `mergeable: false`; последний запуск на точном HEAD — PR CI [#49812541575](https://github.com/SarvasGD/Projects/actions/runs/49812541575), success (16.12.2026) | Ветка и diff всё ещё используют legacy-путь `Google-Search-AI-Chat-Organizer/`, тогда как main использует `GS-AI-Chat-Organizer/`; в workflow ветки также остались старые path filters и push без ограничения main. Не интегрировать как есть: перенести только нужные изменения в актуальную структуру, принять текущие workflow-настройки main и повторить полный PR CI на конечном HEAD |
| [#31](https://github.com/SarvasGD/Projects/pull/31) | ChessKeep — консолидация GDD, roadmap и статусов | Open; head `702d9b1`; compare с main `47f23ce`: diverged, 1 ahead / 45 behind; GitHub `mergeable: false`; review отсутствует; Actions на точном HEAD не запускались (изменения docs-only, не попадают в code-validation path filters) | Перед интеграцией синхронизировать документационную ветку с актуальным main; отдельно перепроверить перенос полезных сведений из удаляемых validation/architecture-документов и актуализировать статус Stage 20 по текущим доказательствам. После этого — Markdown/link и consistency checks; не сливать до устранения расхождений и проверки сохранности содержания |

## GitHub Actions: откуда брались лишние запуски и ошибки

Аудит выборки последних 100 запусков Actions на 18.12.2026:
- 87 запусков относились к Validate Google Search AI Chat Organizer; 84 из них были на ветке organizer-sync-convergence-0.6.1.
- 18 запусков завершились failure: 17 на Organizer branch и 1 на main. Это 11 разных failing HEAD SHA; некоторые уведомления описывали один и тот же commit.
- Причина дублирующих запусков: Organizer workflow был подписан одновременно на push любой ветки и pull_request в main. При наличии PR один push в его head branch создавал два CI-запуска на один SHA — push и pull_request.
- Неудачные коммиты в ветке были промежуточными регрессиями/нестабильностью тестов: последовательный импорт диалогов и priming длинной истории в DOM-тестах, а также таймауты Playwright-сценариев. Эти ошибки устранялись в последующих коммитах; успешный CI на HEAD e3ad5fe... и далее 02fc529... подтверждал исправленные версии.
- Отдельный failure на main — run [#50106057149](https://github.com/SarvasGD/Projects/actions/runs/50106057149): переименование корневого каталога Organizer не сопровождалось обновлением working-directory в workflow. Это исправлено в 059396c....
- Run [#50184190759](https://github.com/SarvasGD/Projects/actions/runs/50184190759) на main HEAD 059396c... завершился success: Manifest V3, JavaScript syntax, DOM smoke tests и Playwright Chromium прошли.

### Сокращение лишних Actions

- Новый конфигурационный прогон на commit 1202381e0084548365b87d6d886da83d61a25e5c завершился success на всех четырёх затронутых workflow: Organizer [#50193282735](https://github.com/SarvasGD/Projects/actions/runs/50193282735), ChessKeep final [#50193282899](https://github.com/SarvasGD/Projects/actions/runs/50193282899), ChessKeep Stage 12 [#50193282964](https://github.com/SarvasGD/Projects/actions/runs/50193282964), HDMS [#50193282786](https://github.com/SarvasGD/Projects/actions/runs/50193282786). Это ожидаемые однократные проверки изменённых workflow, не дубли одного события.
- Старые branch HEAD PR #30 и #31 ещё не включают новые workflow настройки из main. До синхронизации PR #30 может продолжить запускать и push, и pull_request проверки; после обновления head branch должен остаться один PR-прогон.
В текущем workflow-пакете:
- Organizer CI запускается на pull_request к main, на push только main и вручную через workflow_dispatch; push в PR-ветку больше не запускает вторую копию тестов.
- Organizer path filters ограничены manifest.json, content.js, package.json, tests/** и самим workflow. Изменения README, Meta и документации не запускают полный code/browser suite.
- Concurrency оставляет актуальный прогон для каждого PR/ref и отменяет устаревший выполняющийся прогон.
- Финальный ChessKeep workflow и HDMS CI ограничены push в main и PR в main; их больше не запускают push в ветки несвязанных проектов.
- ChessKeep final workflow не запускает Godot regression только из-за изменений README.md и docs/**; ручной запуск через workflow_dispatch сохранён.
- Старые Stage 9–11 workflow оставлены без реструктуризации: они привязаны к историческим именам веток и не входили в текущий active-run noise.

Важно: активные старые PR-ветки пока не обновили свои workflow-файлы. Они могут продолжить использовать старую конфигурацию до синхронизации с main. После обновления ветки должны унаследовать новый порядок запусков.

### Повторная сверка live workflow — 20.12.2026

- В `main` Organizer workflow запускается для PR в `main`, push только в `main` и `workflow_dispatch`; фильтры ограничены текущим каталогом `GS-AI-Chat-Organizer/`, а concurrency отменяет устаревшие прогоны.
- Ветка PR #30 всё ещё содержит прежнюю конфигурацию: `Google-Search-AI-Chat-Organizer/**`, `push` без ограничения ветки и старый `working-directory`. Поэтому её успешный PR run #49812541575 подтверждает тесты старого дерева, но не корректность переноса в текущую структуру main.
- Финальный ChessKeep workflow в `main` исключает `README.md` и `docs/**`; отсутствие запуска на docs-only HEAD PR #31 ожидаемо и не является CI failure.
- HDMS workflow ограничен `HDMS/hdms-mvp/**` и собственным workflow-файлом, на push в main и PR в main.
- Оба открытых PR сейчас `mergeable: false`; reviews и review comments отсутствуют. Ветки сохранены: активные PR не являются кандидатами на cleanup.

## Завершённые ветки Organizer

| Ветка | Последний известный HEAD | Результат |
|---|---|---|
| feature/aimode-classification-prototype-v0.4.0 | 8fb24561edf80069e4efff3eaeb609c837b45fec | Superseded, удалена workflow #49152461098 |
| feature/google-ai-chat-organizer-prototype-gate | 824f6ca6cd4f4a4dc88b517b41f8f73b5351520a | Уникальный ordinary-Google-Search negative case перенесён в PR #19; ветка удалена workflow #49152461098 |
| feature/prototype-v0.4.1-live-dom-audit | d0a83e8e127ca749fa6a468e794d6135775ecc1e | Ahead=0, diff пустой; ветка удалена workflow #49152461098 |
| probe/edit-access-check | 32132639cea5bcaa1fa2af40eafa14b5aa03f661 | Временная probe-ветка, tree совпадал с main; ветка удалена workflow #49152461098 |
| organizer-ui-workflow-0.4.4 | 146a3b50b9e29fef1a55f7a9e0658c126560f1a0 | PR #19 merged; head branch удалена cleanup workflow |

## История PR

| PR | Проект / задача | Статус |
|---|---|---|
| [#19](https://github.com/SarvasGD/Projects/pull/19) | Organizer v0.6.0 reconciliation sync | Merged; merge SHA a15e6ab6f7594f88d4e05db06127d4afe410b11f |
| [#30](https://github.com/SarvasGD/Projects/pull/30) | Organizer v0.6.1 | Open |
| [#31](https://github.com/SarvasGD/Projects/pull/31) | ChessKeep document consolidation | Open |
| [#15](https://github.com/SarvasGD/Projects/pull/15) | Organizer v0.4.0 | Closed without merge; superseded by PR #16 |
| [#16](https://github.com/SarvasGD/Projects/pull/16) | Organizer v0.4.1 | Merged |
| [#17](https://github.com/SarvasGD/Projects/pull/17) | Organizer v0.4.2 | Merged |
| [#18](https://github.com/SarvasGD/Projects/pull/18) | Organizer v0.4.3 | Merged |
| [#24](https://github.com/SarvasGD/Projects/pull/24) | Rival Knight Stage 2 — GDD | Merged |
| [#25](https://github.com/SarvasGD/Projects/pull/25) | Rival Knight Stage 3 — TDD | Merged |
| [#27](https://github.com/SarvasGD/Projects/pull/27) | Rival Knight Stage 4 — ТЗ | Merged |
| [#28](https://github.com/SarvasGD/Projects/pull/28) | Rival Knight — визуальная планка, ревизия 2 ГДД/ТДД/ТЗ | Merged |
| [#29](https://github.com/SarvasGD/Projects/pull/29) | Rival Knight — выдача инкрементов ТЗ-1/ТЗ-6 исполнителю | Merged |

## Правила предотвращения накопления refs

- Текущий общий регламент веток и merge находится в REPOSITORY_GOVERNANCE.md; эта таблица не вводит отдельную альтернативную политику.
- Не создавать отдельные ветки на каждый файл, мелкое исправление или сообщение.
- После merge head branch автоматически удаляется workflow .github/workflows/cleanup-merged-branches.yml.
- Orphan/superseded refs удаляются только через exact-SHA allowlist .github/branch-cleanup.json с повторной проверкой SHA, защиты и open PR.
- Не считать ветку удалённой, пока она действительно не отсутствует в GitHub refs.

## Решение по постоянным веткам проектов — 18.12.2026

Постоянные ветки `project/<slug>` не вводятся. В едином монорепозитории каждая такая ветка неизбежно отстаёт от общей интеграционной `main`, поэтому её регулярная синхронизация создаёт постоянную работу и конфликты. Для небольших безопасных изменений остаётся прямой `main`; для крупной самостоятельной порции, параллельной работы или необходимости изолировать историю создаётся одна временная ветка и PR. После merge временная ветка удаляется; короткие веточные серии коммитов по умолчанию объединяются через Squash and merge. Это согласуется с REPOSITORY_GOVERNANCE.md §§3.1–3.5. Открытые PR #30 и #31 остаются отдельными временными ветками и не переименовываются в постоянные project/* refs.
