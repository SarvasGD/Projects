# Реестр веток и Pull Request

**Срез:** 12.12.2026 (повторная сверка refs и аудит четырёх исторических веток Organizer). **Репозиторий:** SarvasGD/Projects. **Снимок main до этого обновления реестра:** `3db866f37b0f5fa1ad2977a61a098e7ccd36f987`. Все ahead/behind ниже пересчитаны относительно этого SHA; следующий коммит обновления реестра сдвинет main на один коммит.

## Текущее состояние

- В актуальном списке GitHub на момент снимка: 6 refs — `main` и 5 рабочих веток. Из рабочих: `organizer-ui-workflow-0.4.4` плюс четыре исторические ветки Organizer. `feature/rkms-tz-specs` уже отсутствует после merge PR #29.
- Открыт один PR: #19 (Google Search AI Chat Organizer v0.6.0). PR #29 закрыт как merged 10.12.2026.
- Текущая Organizer-ветка — только `organizer-ui-workflow-0.4.4` (PR #19), вне cleanup. Из четырёх исторических веток три готовы к удалению; `feature/google-ai-chat-organizer-prototype-gate` временно сохранена из-за одного уникального браузерного regression-сценария (см. ниже).
- Настройка `delete_branch_on_merge` ранее была подтверждена как `false`. Доступный GitHub connector не предоставляет DELETE для refs: в этом аудите физически не удалена ни одна ветка. Три кандидата имеют статус готовности к удалению, а не `deleted`.

## Ветки

| Ветка | HEAD | Ahead / behind | Связанный PR | Содержимое / решение | Статус |
|---|---|---:|---|---|---|
| `main` | `3db866f37b0f` | — | — | Проверенная основная ветка; PR #29 и предыдущие этапы Rival Knight уже включены | **active / canonical** |
| `organizer-ui-workflow-0.4.4` | `7ffe532a9479` | 7 / 282 | [#19](https://github.com/SarvasGD/Projects/pull/19) | Organizer v0.6.0: reconciliation sync, импорт, identity hardening, tests/docs. HEAD не менялся; PR #19 открыт, mergeable, review submissions и review threads отсутствуют. CI на его HEAD ранее прошёл; merge заблокирован до независимого adversarial review и разбора P0/P1 | **active / review gate** |
| `feature/rkms-tz-specs` | `db94e0ac1a3d` (+ коммиты синхронизации реестров/плана и фикс снимка refs) | 3 / 0 | [#29](https://github.com/SarvasGD/Projects/pull/29) | Rival Knight: выдача инкрементов — спеки ТЗ-1 «Каркас и симуляция» и ТЗ-6 «Графический стенд планки» (Docs/), обновление план-проекта, синхронизация реестров и фикс снимка refs той же партией | **active / review gate** |
| `feature/aimode-classification-prototype-v0.4.0` | `8fb24561edf8` | 51 / 414 | [#15](https://github.com/SarvasGD/Projects/pull/15), закрыт без merge | Старый Organizer v0.4.0, 14 изменённых путей. PR #15 заменён PR #16 (v0.4.1, merged); текущие identity/sync/tests/docs развиты дальше в main и PR #19. Уникальной ценности не осталось | **superseded / ready for deletion** |
| `feature/google-ai-chat-organizer-prototype-gate` | `824f6ca6cd4f` | 45 / 421 | Нет | Старая линия Organizer v0.4.0, 13 изменённых путей; старый `content.js`, config и 2 из 3 E2E-сценариев superseded. Один сценарий не найден в main или активной ветке PR #19: обычный URL `/search?q=...` без `udm=50` не должен монтировать Organizer или скрывать native history. В main/PR #19 browser harness проверяет AI Mode (`udm=50`), но не обычный Search. Сценарий ценен из-за прежней регрессии поискового мусора; ветка сохранена только как источник этого теста до безопасного переноса после review #19. Не вливать её целиком | **retained for next iteration** |
| `feature/prototype-v0.4.1-live-dom-audit` | `d0a83e8e127c` | 0 / 394 | Нет | HEAD — предок main; ahead=0, итоговый файловый diff пустой. Уникальных коммитов/материалов и зависимостей нет | **already contained in main / ready for deletion** |
| `probe/edit-access-check` | `32132639cea5` | 3 / 252 | Нет | Три временных probe-коммита; итоговый tree совпадает с main (файловый diff пустой). Последний коммит удаляет временный `_probe_edit_check.md` из `Rival Knight Might and Shield/Docs/`; в финальном tree его нет. В Organizer-коде/доках нет уникального содержимого, активной задачи/PR нет | **temporary probe completed / ready for deletion** |

### Завершённые ветки Rival Knight

| Ветка | PR | Merge SHA | Текущее состояние |
|---|---:|---|---|
| `feature/rkms-stage-2-gdd` | [#24](https://github.com/SarvasGD/Projects/pull/24) | `bea3d28669fa540718a6adc9ee7757e894edb1d3` | PR merged 10.12.2026. В актуальном списке refs ветка отсутствует |
| `feature/rkms-stage-3-tdd` | [#25](https://github.com/SarvasGD/Projects/pull/25) | `d341fcd92839a9f4b3f7c9759527d799c5b6d3d2` | PR merged 10.12.2026 после #24. В актуальном списке refs ветка отсутствует |
| `feature/rkms-stage-4-tz` | [#27](https://github.com/SarvasGD/Projects/pull/27) | `5971bf7bc671e76c43360e3354c08be3a47128e6` | PR merged 10.12.2026 после #25. В актуальном списке refs ветка отсутствует |
| `feature/rkms-visual-bar` | [#28](https://github.com/SarvasGD/Projects/pull/28) | `0e4a7f9d7d22bf8173e3de87b8b41e4d8884eb5a` | PR merged (squash) 11.12.2026 по явному подтверждению владельца. В актуальном списке refs ветка отсутствует (проверено 11.12.2026) |

Активная ветка проекта: `feature/rkms-tz-specs` — PR #29 (выдача инкрементов ТЗ-1/ТЗ-6 + синхронизация реестров); в cleanup не входит.

## Pull Requests

| PR | Назначение | Состояние | Проверки / ограничения |
|---|---|---|---|
| [#19](https://github.com/SarvasGD/Projects/pull/19) | Organizer v0.6.0 reconciliation sync | **Open**; head `7ffe532a9479897082892eed5a6109e120a758ad` | Два CI check runs завершились success 08.12.2026: 66/66 DOM tests + Playwright Chromium. Review submissions и review threads отсутствуют. Проектный регламент запрещает merge до фактического независимого adversarial review и устранения P0/P1. Оставить активным |
| [#24](https://github.com/SarvasGD/Projects/pull/24) | Rival Knight Stage 2 — GDD | **Merged** 10.12.2026 | Merge SHA `bea3d28669fa540718a6adc9ee7757e894edb1d3` |
| [#25](https://github.com/SarvasGD/Projects/pull/25) | Rival Knight Stage 3 — TDD | **Merged** 10.12.2026 | Merge SHA `d341fcd92839a9f4b3f7c9759527d799c5b6d3d2`; после #24 |
| [#27](https://github.com/SarvasGD/Projects/pull/27) | Rival Knight Stage 4 — ТЗ | **Merged** 10.12.2026 | Merge SHA `5971bf7bc671e76c43360e3354c08be3a47128e6`; после #25 |
| [#28](https://github.com/SarvasGD/Projects/pull/28) | Rival Knight — визуальная планка, ревизия 2 ГДД/ТДД/ТЗ | **Merged** 11.12.2026 | Squash-merge SHA `0e4a7f9d7d22bf8173e3de87b8b41e4d8884eb5a`; по явному подтверждению владельца («вливай»). Изменения документальные (3 файла, +37/−21) + синхронизация реестров тем же PR |
| [#29](https://github.com/SarvasGD/Projects/pull/29) | Rival Knight — выдача инкрементов ТЗ-1/ТЗ-6 исполнителю | **Merged 10.12.2026**; branch ref `feature/rkms-tz-specs` отсутствует | Merge SHA `ad5965fd2312600efb92db4fc1c31558d5c4c29d`; 3 коммита, 6 изменённых файлов; изменения документальные, активной ветки больше нет |

## Группировка по проектам

### Google Search AI Chat Organizer (`Google-Search-AI-Chat-Organizer/`)

Все четыре ветки ниже — исторические рабочие ветки одного и того же проекта Organizer. Названия `aimode-classification`, `prototype-gate`, `live-dom-audit` и `probe/edit-access-check` описывают старые технические задачи/проверки внутри Organizer, а не самостоятельные проекты или отдельные продукты:

- `feature/aimode-classification-prototype-v0.4.0` — старый прототип классификации v0.4.0, superseded PR #16 и последующей реализацией.
- `feature/google-ai-chat-organizer-prototype-gate` — старый prototype gate/E2E. Код и два сценария заменены; один guard для обычного Google Search пока уникален и сохранён для переноса после review PR #19.
- `feature/prototype-v0.4.1-live-dom-audit` — историческая проверка живого DOM; HEAD уже предок main.
- `probe/edit-access-check` — временная probe-ветка, связанная с аудитом доступа; её финальный tree совпадает с main, а единственный упомянутый файл-проверка находился вне Organizer и удалён до HEAD.

Единственная активная ветка этого проекта — `organizer-ui-workflow-0.4.4`, связанная с PR #19. Она не входит в список cleanup и должна оставаться открытой до независимого adversarial review и закрытия P0/P1.

### Rival Knight (`Rival Knight Might and Shield/`)

Активная ветка — `feature/rkms-tz-specs` (PR #29): выдача исполнителю (рекомендация Kimi K3.1 Pro) инкрементов ТЗ-1 «Каркас и симуляция» и ТЗ-6 «Графический стенд планки» — Этап 4 (реализация кор-прототипа) в работе. Ревизия 2 слита PR #28 11.12.2026 по подтверждению владельца; ветка `feature/rkms-visual-bar` после merge из refs исчезла. Ветки stage-2/3/4 также в refs отсутствуют. Ожидаются ветки исполнителя `feature/proto-1` и `feature/proto-6` с PR на приёмку Продюсеру по чек-листам ТЗ-прототип §4.

## Решение по cleanup

Четыре ветки со статусом ready for deletion проверены по текущему main, PR, commit graph и итоговому файловому diff. Ни одна не является открытой PR-веткой или заявленной активной зависимостью. Их удаление является следующим штатным шагом cleanup. Слитые ветки Rival Knight (stage-2/3/4, visual-bar) в refs отсутствуют и в cleanup не нуждаются.

**Физически не удалены:** в подключённом GitHub toolset нет delete-branch/delete-ref действия. Чтение GitHub API подтверждает список веток, но доступный fetch — только GET; update_ref умеет перемещать ветку, а не удалять её, поэтому не используется как имитация удаления. Repository setting `delete_branch_on_merge=false`; изменить настройки репозитория через текущий toolset также нельзя. При появлении поддерживаемого удаления удалить четыре refs выше и обновить этот реестр. Не оставлять их как активные рабочие ветки и не создавать новые ветки взамен до реальной необходимости.

## Прочие сведения

- PR #15 закрыт без merge и заменён PR #16; владелец оставил явное подтверждение superseded. PR #16, #17 и #18 слиты в main.
- На merge PR #24/#25/#27 GitHub подтвердил `merged=true`; все три изменения документальные (Markdown). Для их HEAD workflow/check runs не найдено.
- PR #28 влит 11.12.2026 squash-merge (`0e4a7f9d7d22bf8173e3de87b8b41e4d8884eb5a`) по явному подтверждению владельца («вливай»). До влития содержал 3 документа ревизии 2 (+37/−21) и синхронизацию трёх реестров; создание PR потребовало повторных попыток из-за 500 на POST /pulls — при повторении ошибки проверить формат head (`owner:branch`). После merge ветка `feature/rkms-visual-bar` из refs исчезла (в сверке списка веток 11.12.2026 не значится).
- PR #29 создан 11.12.2026 с head в формате `owner:branch` — создан с первой попытки; практика подтверждена.
- Иные доступные отдельные репозитории CV, Hero_Defence, Pixel-Wars и Communication_module ранее были проверены: только main, открытых PR не обнаружено. Эта запись относится к снимку предыдущего аудита и не утверждает свежую ревизию их веток.
- Ahead/behind — вспомогательная метрика. Само по себе большое число behind не решает судьбу ветки; решение основано на актуальной задаче, PR/dependencies и судьбе уникального diff.
