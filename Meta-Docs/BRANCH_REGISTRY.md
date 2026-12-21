# Реестр веток и Pull Request

**Срез:** 21.12.2026. **Репозиторий:** SarvasGD/Projects. Main HEAD на момент среза: `9a0493c82936aa719d6a3f5799d1a0f6722b7b0e`; перед Git-действиями всё равно сверяй live refs.  
Это оперативная сводка; перед merge/cleanup всегда проверяй live GitHub refs, compare, PR и CI.

## Текущее состояние refs

Последняя фактическая проверка вернула четыре ветки. Main SHA намеренно перепроверяется live, а не считается постоянным значением в этом файле.

| Ветка | HEAD на последнюю проверку | Назначение | Статус |
|---|---|---|---|
| main | live; HEAD сверять через GitHub перед любым Git-действием | Основная интеграционная ветка рабочего пространства | active / canonical |
| organizer-sync-convergence-0.6.1 | `02fc52976f71023d1d99019b6e130431b04dcb24` | Organizer v0.6.1, PR #30 | active / PR open / diverged; 50 ahead / 199 behind на main HEAD `9a0493c` (срез 21.12; compare динамический) |
| organizer-v061-main-migration | `c6e58bcf3236c55256d4a9ae95e03dd593fe1ebf` | Перенос уникальных изменений PR #30 в текущий путь Organizer, PR #32 | active / PR open / draft; 7 ahead / 0 behind на main HEAD `9a0493c`; повторный CI по исправленным тестам ожидается |
| docs/chesskeep-docs-consolidation-2026-12-16 | `702d9b11ea38645c9dd9cad4548bd050e42f4d51` | Устаревшая консолидация документов ChessKeep, PR #31 | superseded / PR closed without merge / ref retained for traceability |

## Активные Pull Request

| PR | Проект / задача | Live-состояние | Что требуется дальше |
|---|---|---|---|

| [#30](https://github.com/SarvasGD/Projects/pull/30) | Organizer v0.6.1 — legacy-кандидат крупной MVP-вехи | Open; head `02fc529`; live compare с main HEAD `9a0493c`: diverged, 50 ahead / 199 behind; `mergeable: false`; последний известный CI на старом HEAD — [#49812541575](https://github.com/SarvasGD/Projects/actions/runs/49812541575), success (16.12.2026) | Не интегрировать старую ветку целиком. Уникальный код/тесты точечно переносятся в актуальную структуру через PR #32 |
| [#32](https://github.com/SarvasGD/Projects/pull/32) | Organizer v0.6.1 — перенос в актуальный путь проекта | Open / draft; head `c6e58bc`; compare с main HEAD `9a0493c`: ahead 7 / behind 0; compare `ahead`; предыдущий CI на head `fb83c62` ещё выполняется после исправления version fixture; актуальный head `c6e58bc` требует своего прогона | Проверить финальный PR CI на точном актуальном HEAD, затем обновить канонические проектные документы и решить судьбу #30 как superseded после полного переноса уникальных изменений |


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
- Открытая ветка PR #30 ещё не включает новые workflow-настройки из main и до синхронизации может продолжать запускать и push, и pull_request проверки. После обновления head branch должен остаться один PR-прогон. PR #31 уже закрыт без merge как superseded.
В текущем workflow-пакете:
- Organizer CI запускается на pull_request к main, на push только main и вручную через workflow_dispatch; push в PR-ветку больше не запускает вторую копию тестов.
- Organizer path filters ограничены manifest.json, content.js, package.json, tests/** и самим workflow. Изменения README, Meta и документации не запускают полный code/browser suite.
- Concurrency оставляет актуальный прогон для каждого PR/ref и отменяет устаревший выполняющийся прогон.
- Финальный ChessKeep workflow и HDMS CI ограничены push в main и PR в main; их больше не запускают push в ветки несвязанных проектов.
- ChessKeep final workflow не запускает Godot regression только из-за изменений README.md и docs/**; ручной запуск через workflow_dispatch сохранён.
- Старые Stage 9–11 workflow оставлены без реструктуризации: они привязаны к историческим именам веток и не входили в текущий active-run noise.

Важно: PR #30 не синхронизирован с актуальным main и продолжает использовать старые workflow-файлы до переноса функциональных изменений в текущую структуру. PR #31 закрыт без merge как superseded; его ветка сохранена для трассируемости и не является активной.

### File-level reconciliation — PR #30 vs current main, 21.12.2026

**Сверка refs:** main HEAD на момент сравнения `21d5a19b9930c09df1010221ddd11cbe0738cf41`; PR head `02fc52976f71023d1d99019b6e130431b04dcb24`; compare `diverged`, 50 ahead / 196 behind, `mergeable: false`. После записей аудита main продвинулся; перед любым следующим действием compare и mergeability перепроверить live.

PR содержит 11 изменённых файлов, все под устаревшим путём `Google-Search-AI-Chat-Organizer/`; актуальный проект в main находится в `GS-AI-Chat-Organizer/`. Не интегрировать PR целиком и не восстанавливать legacy-каталог или его workflow.

**Уникальные технические изменения в branch code/test:**
- `content.js`: детерминированный tie-break конфликтующих cross-tab записей с одинаковым `updatedAt`; приоритет активной записи над скрытым/pending recovery snapshot.
- `content.js`: нормализация собственного `importJob` перед сравнением с событием `chrome.storage.onChanged`, чтобы собственное storage echo не отменяло generation/первый importer timer.
- `content.js`: единый предел `MAX_IMPORT_ITEMS = 100000` для queue/processed/failed/positions и согласованный предел `aria-setsize`.
- `content.js`: расчёт лимита history priming по scroll geometry и `aria-setsize` (нижняя планка 120, верхняя 10 000); задержанная публикация полного snapshot после возврата scroll и обработки virtualized DOM remount.
- `content.js` test hooks: управляемые задержки priming/importer step; runtime version становится 0.6.1.
- `tests/smoke.test.js`: 15 отсутствующих в текущем main проверок (82 vs 67): long-history priming; 4-level folder structure/UI; drag-drop; parent-folder deletion; full-text search; Markdown export; verified-ID re-key; cross-tab continuation/tie-break; importer single/multi-session; сохранение состояния сверх старого 20k cap; version consistency.
- `tests/browser-smoke.cjs`: дополнительные Chromium UI flows — создание папки, drag/drop, full-text search и фактическая Markdown download.

**Классификация остальных файлов:**
- `manifest.json`, `package.json`: только version bump 0.6.0 → 0.6.1; переносить вместе с code candidate при интеграции.
- `README.md`: candidate summary и история v0.6.1; не переносить старые HEAD/CI references без повторной проверки.
- четыре документа в `Документация/`: добавлены сведения о v0.6.1 candidate, тестовом покрытии и исторических CI. Это полезные факты, но в тексте есть устаревшие SHA/CI и конфликтующие упоминания independent review; синхронизировать выборочно после проверки кода, не заменять ими текущие документы.
- PR не изменяет текущие workflow-файлы. Наследуемый workflow ветки и старые фильтры остаются устаревшими; не возвращать их.

**План интеграции / фактический прогресс:** временная ветка `organizer-v061-main-migration` создана от current main `9a0493c`. В неё точечно перенесены `content.js`, 15 новых DOM regressions, расширенные Chromium flows, `manifest.json` и `package.json` v0.6.1. Draft PR #32 открыт; diff — пять текущих файлов под `GS-AI-Chat-Organizer/`. После одной ошибки старой version fixture добавлена отдельная регрессия на поведение диагностики при version upgrade; текущий branch HEAD `c6e58bc` содержит 7 commits ahead / 0 behind от исходной базы. CI #50809068967 на предыдущем HEAD `134200b` завершился failure из-за несогласованной тестовой фикстуры; повторный run #50809649444 проверяет промежуточный HEAD `fb83c62`. Для актуального HEAD `c6e58bc` нужен отдельный PR CI. PR #30 остаётся открытым и неизменённым; без force-push и merge старой ветки.

### Повторная сверка live workflow — 20.12.2026

- В `main` Organizer workflow запускается для PR в `main`, push только в `main` и `workflow_dispatch`; фильтры ограничены текущим каталогом `GS-AI-Chat-Organizer/`, а concurrency отменяет устаревшие прогоны.
- Ветка PR #30 всё ещё содержит прежнюю конфигурацию: `Google-Search-AI-Chat-Organizer/**`, `push` без ограничения ветки и старый `working-directory`. Поэтому её успешный PR run #49812541575 подтверждает тесты старого дерева, но не корректность переноса в текущую структуру main. На срезе 21.12.2026 live compare показывает 50 commits ahead / 195 behind относительно main HEAD `7a1d5f7`; перед дальнейшей интеграцией сравнение нужно повторить.
- Финальный ChessKeep workflow в `main` исключает `README.md` и `docs/**`; отсутствие запуска на docs-only HEAD закрытой ветки PR #31 ожидаемо и не является CI failure.
- HDMS workflow ограничен `HDMS/hdms-mvp/**` и собственным workflow-файлом, на push в main и PR в main.
- На срезе открыты PR #30 и draft PR #32; #30 имеет `mergeable: false`, #32 основан на current main и переносит функции в актуальный путь.  PR #31 закрыт без merge; обе рабочие ветки пока сохранены, #30 остаётся активной, #31 — только для трассируемости.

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
| [#30](https://github.com/SarvasGD/Projects/pull/30) | Organizer v0.6.1, legacy path; supersession pending migration validation | Open |
| [#32](https://github.com/SarvasGD/Projects/pull/32) | Organizer v0.6.1, selective migration onto current project path | Open / draft |
| [#31](https://github.com/SarvasGD/Projects/pull/31) | ChessKeep document consolidation | Closed without merge; superseded by main consolidation; branch retained for traceability |
| [#15](https://github.com/SarvasGD/Projects/pull/15) | Organizer v0.4.0 | Closed without merge; superseded by PR #16 |
| [#16](https://github.com/SarvasGD/Projects/pull/16) | Organizer v0.4.1 | Merged |
| [#17](https://github.com/SarvasGD/Projects/pull/17) | Organizer v0.4.2 | Merged |
| [#18](https://github.com/SarvasGD/Projects/pull/18) | Organizer v0.4.3 | Merged |
| [#24](https://github.com/SarvasGD/Projects/pull/24) | Rival Knight Stage 2 — GDD | Merged |
| [#25](https://github.com/SarvasGD/Projects/pull/25) | Rival Knight Stage 3 — TDD | Merged |
| [#27](https://github.com/SarvasGD/Projects/pull/27) | Rival Knight Stage 4 — ТЗ | Merged |
| [#28](https://github.com/SarvasGD/Projects/pull/28) | Rival Knight — визуальная планка, ревизия 2 ГДД/ТДД/ТЗ | Merged |
| [#29](https://github.com/SarvasGD/Projects/pull/29) | Rival Knight — выдача инкрементов ТЗ-1/ТЗ-6 исполнителю | Merged |

## Отдельные доступные репозитории экосистемы — refs на 20.12.2026

Эта таблица расширяет обзор Git-экосистемы за пределы монорепозитория. Сверялись только Git refs/PR/tags; наличие единственной ветки `main` не является подтверждением актуальности содержимого проекта.

| Репозиторий | Default branch / HEAD | Другие ветки | Открытые PR | Теги | Следующее действие |
|---|---|---|---|---|---|
| [SarvasGD/Hero_Defence](https://github.com/SarvasGD/Hero_Defence) | `main` · `1606a4d5e50ad38e8a1552af26df952ea5c9c879` | Нет | Нет | Нет | Позже включить проект в аудит точки входа и классификации; не менять продуктовые материалы без отдельной необходимости |
| [SarvasGD/CV](https://github.com/SarvasGD/CV) | `main` · `e119870acf5d0758f5307aeb69b62f0db96c4d75` | Нет | Нет | Нет | Git-метаданные зафиксированы; содержимое и реализацию не изменять вне отдельной задачи CV |
| [SarvasGD/Pixel-Wars](https://github.com/SarvasGD/Pixel-Wars) | `main` · `8cabfb5e9ad74ffae12635c0b47600eb609c6e38` | Нет | Нет | Нет | Позже проверить точку входа и классификацию артефактов без продуктового рефакторинга |
| [SarvasGD/Communication_module](https://github.com/SarvasGD/Communication_module) | `main` · `18fc3559e364768f169cc713880d003757c53b98` | Нет | Нет | Нет | Позже проверить README, актуальную задачу и evidence; код менять только при отдельном техническом основании |

В текущем доступном GitHub-списке владельца обнаружено 5 репозиториев: `SarvasGD/Projects` и четыре репозитория выше. Это снимок доступности подключения на указанную дату, а не утверждение, что у владельца нет иных репозиториев вне текущего подключения.

## Правила предотвращения накопления refs

- Текущий общий регламент веток и merge находится в REPOSITORY_GOVERNANCE.md; эта таблица не вводит отдельную альтернативную политику.
- Не создавать отдельные ветки на каждый файл, мелкое исправление или сообщение.
- После merge head branch автоматически удаляется workflow .github/workflows/cleanup-merged-branches.yml.
- Orphan/superseded refs удаляются только через exact-SHA allowlist .github/branch-cleanup.json с повторной проверкой SHA, защиты и open PR.
- Не считать ветку удалённой, пока она действительно не отсутствует в GitHub refs.

## Решение по постоянным веткам проектов — 18.12.2026

Постоянные ветки `project/<slug>` не вводятся. В едином монорепозитории каждая такая ветка неизбежно отстаёт от общей интеграционной `main`, поэтому её регулярная синхронизация создаёт постоянную работу и конфликты. Для небольших безопасных изменений остаётся прямой `main`; для крупной самостоятельной порции, параллельной работы или необходимости изолировать историю создаётся одна временная ветка и PR. После merge временная ветка удаляется; короткие веточные серии коммитов по умолчанию объединяются через Squash and merge. Это согласуется с REPOSITORY_GOVERNANCE.md §§3.1–3.5. Открытые PR #30 и #31 остаются отдельными временными ветками и не переименовываются в постоянные project/* refs.
