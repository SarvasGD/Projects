# Реестр веток и Pull Request

**Срез:** 24.12.2026. **Репозиторий:** SarvasGD/Projects. Main HEAD намеренно не закреплён в статическом виде: после изменения этого файла он сразу устаревает; перед любым Git-действием сверяй live refs.  
Это оперативная сводка; перед merge/cleanup всегда проверяй live GitHub refs, compare, PR и CI.

## Текущее состояние refs

Live-проверка 24.12.2026 вернула ровно три ветки: `main`, историческую `organizer-sync-convergence-0.6.1` и сохранённую ветку закрытого PR #31. Ветка `organizer-v061-main-migration` после merge PR #32 отсутствует. Main SHA намеренно перепроверяется live, а не считается постоянным значением в этом файле.

| Ветка | HEAD на последнюю проверку | Назначение | Статус |
|---|---|---|---|
| main | live — SHA получать непосредственно перед любым действием; не хранить фиксированное значение здесь | Основная интеграционная ветка рабочего пространства | active / canonical; Organizer v0.6.1 integrated |
| organizer-sync-convergence-0.6.1 | `02fc52976f71023d1d99019b6e130431b04dcb24` | Исходный legacy-кандидат Organizer v0.6.1, PR #30 | superseded / PR closed without merge; ref retained for traceability |
| docs/chesskeep-docs-consolidation-2026-12-16 | `702d9b11ea38645c9dd9cad4548bd050e42f4d51` | Устаревшая консолидация документов ChessKeep, PR #31 | superseded / PR closed without merge / ref retained for traceability |

## Активные Pull Request

| PR | Проект / задача | Live-состояние | Что требуется дальше |
|---|---|---|---|

| — | Нет открытых PR по live-проверке 24.12.2026 | PR #30 и #31 — closed without merge; PR #32 — merged. Перед новыми Git-действиями перепроверять live API | — |




### Live-проверка refs и PR — 24.12.2026

| Ref / PR | Live-состояние | Сравнение с текущим main | Решение |
|---|---|---|---|
| `main` | canonical; compare выполнен от HEAD `0e96a24bec48f364b6e56aa087b78c52fbdf160f` (этот SHA — только база снимка) | canonical | Перед действием получить новый live HEAD |
| `organizer-sync-convergence-0.6.1` / PR #30 | Ref существует: `02fc52976f71023d1d99019b6e130431b04dcb24`; PR closed, not merged | diverged; 50 ahead / 446 behind; mergeable=false | Superseded после выборочного переноса уникальных изменений в PR #32; не возобновлять и не мержить |
| `docs/chesskeep-docs-consolidation-2026-12-16` / PR #31 | Ref существует: `702d9b11ea38645c9dd9cad4548bd050e42f4d51`; PR closed, not merged | diverged; 1 ahead / 445 behind; mergeable=false | Superseded текущей консолидацией ChessKeep в main; не возобновлять и не мержить |
| PR #32 | Closed, merged; merge SHA `79f505dd629fe09fa262126d2804e63ba05ae562` | Head branch `organizer-v061-main-migration` отсутствует | Интеграция завершена; code/test CI остаётся историческим evidence по своему HEAD |
| Open PRs | Нет | — | Нового интеграционного действия не требуется |

Числа ahead/behind и mergeable — снимок на 24.12.2026, а не постоянный атрибут refs. Они показывают, почему старые ветки не нужно «догонять»: у них сохранилась только историческая ценность, а перенос нужной работы уже завершён или заменён актуальным содержимым main.

Для отдельных репозиториев 24.12.2026 повторно проверены default branch/HEAD, полный список веток через пагинацию и открытые PR. Теги через доступный GitHub-коннектор подтвердить не удалось; поэтому в таблице они явно помечены как не сверенные на эту дату, а значение «нет» оставлено только как предыдущий известный срез 20.12.2026.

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
- Историческая ветка PR #30 не включает новые workflow-настройки из main и использовала старые фильтры/push triggers. PR #30 закрыт без merge; повторно активировать её или интегрировать целиком не нужно. PR #31 также закрыт без merge как superseded.
В текущем workflow-пакете:
- Organizer CI запускается на pull_request к main, на push только main и вручную через workflow_dispatch; push в PR-ветку больше не запускает вторую копию тестов.
- Organizer path filters ограничены manifest.json, content.js, package.json, tests/** и самим workflow. Изменения README, Meta и документации не запускают полный code/browser suite.
- Concurrency оставляет актуальный прогон для каждого PR/ref и отменяет устаревший выполняющийся прогон.
- Финальный ChessKeep workflow и HDMS CI ограничены push в main и PR в main; их больше не запускают push в ветки несвязанных проектов.
- ChessKeep final workflow не запускает Godot regression только из-за изменений README.md и docs/**; ручной запуск через workflow_dispatch сохранён.
- Старые Stage 9–11 workflow оставлены без реструктуризации: они привязаны к историческим именам веток и не входили в текущий active-run noise.

PR #30 закрыт без merge как superseded: уникальные изменения сохранены в v0.6.1 merge; legacy branch оставлена для трассируемости. PR #32 merged в main, его migration branch автоматически удалена. PR #31 закрыт без merge; его branch сохранена для трассируемости.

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

**Итог интеграции:** PR #32 merged через Squash and merge в `main`, merge commit `79f505dd629fe09fa262126d2804e63ba05ae562`. В main интегрированы `content.js`, 83 DOM smoke tests, расширенные Chromium flows, manifest/package v0.6.1, обновлённые README/архитектура/инструментарий/план/Roadmap/QA-регламент и path-scoped instructions. Финальный code/test HEAD до docs-only коммитов `c6e58bcf3236c55256d4a9ae95e03dd593fe1ebf`; CI [#50809727866](https://github.com/SarvasGD/Projects/actions/runs/50809727866) passed: Manifest V3, JS syntax, 83/83 DOM tests, Playwright Chromium. PR #30 закрыт без merge, его ветка оставлена для трассируемости. Ветка PR #32 удалена GitHub после squash merge.

### Повторная сверка live workflow — 20.12.2026

- В `main` Organizer workflow запускается для PR в `main`, push только в `main` и `workflow_dispatch`; фильтры ограничены текущим каталогом `GS-AI-Chat-Organizer/`, а concurrency отменяет устаревшие прогоны.
- Историческая ветка PR #30 содержала прежнюю конфигурацию `Google-Search-AI-Chat-Organizer/**`, push без ограничения ветки и старый `working-directory`. Её успешный PR run #49812541575 относится к старому дереву и не является доказательством для v0.6.1 в main. Ветка оставлена для трассируемости; PR закрыт без merge.
- Финальный ChessKeep workflow в `main` исключает `README.md` и `docs/**`; отсутствие запуска на docs-only HEAD закрытой ветки PR #31 ожидаемо и не является CI failure.
- HDMS workflow ограничен `HDMS/hdms-mvp/**` и собственным workflow-файлом, на push в main и PR в main.
- После merge PR #32 и close PR #30 на main нет открытых PR; legacy branch #30 и ChessKeep docs branch #31 оставлены только для трассируемости.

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
| [#30](https://github.com/SarvasGD/Projects/pull/30) | Organizer v0.6.1, legacy path | Closed without merge; superseded by PR #32 |
| [#32](https://github.com/SarvasGD/Projects/pull/32) | Organizer v0.6.1, selective migration onto current project path | Merged; squash merge SHA `79f505dd629fe09fa262126d2804e63ba05ae562`; final CI #50809727866 success (83/83 DOM + Chromium) |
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
| [SarvasGD/Hero_Defence](https://github.com/SarvasGD/Hero_Defence) | `main` · `8f5d3a9b1ba468ac4a2b079e0c76452d907881c2` | Нет | Нет | Не сверены 24.12 (последний известный срез 20.12 — нет) | README-навигатор добавлен; PDF-содержание не проверено. Дальше — только постановочная сверка документов, без продуктовой реструктуризации |
| [SarvasGD/CV](https://github.com/SarvasGD/CV) | `main` · `1fbf7e2f455f235a2b08fcde9c3b91595bb2f316` (24.12.2026) | Нет | Нет | Не сверены 24.12 (последний известный срез 20.12 — нет) | Git-метаданные актуализированы; содержимое и реализацию не изменять вне отдельной задачи CV |
| [SarvasGD/Pixel-Wars](https://github.com/SarvasGD/Pixel-Wars) | `main` · `7f2a2e22044c792ed64fe965043f249676fabf00` | Нет | Нет | Не сверены 24.12 (последний известный срез 20.12 — нет) | README-навигатор добавлен; HTML/MHTML классифицированы как UX-экспорт, автономность и image.png не проверены |
| [SarvasGD/Communication_module](https://github.com/SarvasGD/Communication_module) | `main` · `18fc3559e364768f169cc713880d003757c53b98` | Нет | Нет | Не сверены 24.12 (последний известный срез 20.12 — нет) | Существующий README проверен, точка входа достаточна; изменений не требовалось |

В текущем доступном GitHub-списке владельца обнаружено 5 репозиториев: `SarvasGD/Projects` и четыре репозитория выше. Это снимок доступности подключения на указанную дату, а не утверждение, что у владельца нет иных репозиториев вне текущего подключения.

## Правила предотвращения накопления refs

- Текущий общий регламент веток и merge находится в REPOSITORY_GOVERNANCE.md; эта таблица не вводит отдельную альтернативную политику.
- Не создавать отдельные ветки на каждый файл, мелкое исправление или сообщение.
- После merge head branch автоматически удаляется workflow .github/workflows/cleanup-merged-branches.yml.
- Orphan/superseded refs удаляются только через exact-SHA allowlist .github/branch-cleanup.json с повторной проверкой SHA, защиты и open PR.
- Не считать ветку удалённой, пока она действительно не отсутствует в GitHub refs.

## Решение по постоянным веткам проектов — 18.12.2026

Постоянные ветки `project/<slug>` не вводятся. В едином монорепозитории каждая такая ветка неизбежно отстаёт от общей интеграционной `main`, поэтому её регулярная синхронизация создаёт постоянную работу и конфликты. Для небольших безопасных изменений остаётся прямой `main`; для крупной самостоятельной порции, параллельной работы или необходимости изолировать историю создаётся одна временная ветка и PR. После merge временная ветка удаляется; короткие веточные серии коммитов по умолчанию объединяются через Squash and merge. Это согласуется с REPOSITORY_GOVERNANCE.md §§3.1–3.5. Исторические refs #30 и #31 сохранены после закрытия без merge для трассируемости; постоянные project/* ветки не создаются.
