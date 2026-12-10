# Реестр веток и Pull Request

**Срез:** 11.12.2026. **Репозиторий:** SarvasGD/Projects. **Снимок main для этого реестра:** `461194acbe9ac380db4f5c8ce5c33c64b0f38db6` (main не двигался при создании PR #28; обновление реестра выполняется коммитом в ветке `feature/rkms-visual-bar`). Метрики ahead/behind относятся к выполненному сравнению и не пересчитаны после мета-коммитов.

## Текущее состояние

- В списке GitHub: 7 веток всего — main и 6 рабочих.
- Открыты два PR: #19 (Google Search AI Chat Organizer v0.6.0) и #28 (Rival Knight — визуальная планка, ревизия 2 документов).
- Рабочих веток для завершённых этапов Rival Knight Stage 2–4 в текущем списке GitHub нет после последовательного merge #24 → #25 → #27; новая активная ветка проекта — `feature/rkms-visual-bar`.
- Две рабочих ветки активны: `organizer-ui-workflow-0.4.4` (PR #19) и `feature/rkms-visual-bar` (PR #28). Четыре ветки проверены и готовы к удалению. **Все четыре кандидата на удаление относятся к одному проекту — Google Search AI Chat Organizer (`Google-Search-AI-Chat-Organizer/`). Это не четыре проекта и не четыре отдельных направления разработки.**
- Настройка репозитория `delete_branch_on_merge` возвращает `false`. Текущий набор GitHub-инструментов не предоставляет операцию DELETE для refs: физическое удаление четырёх кандидатов не выполнено и не должно обозначаться как завершённое.

## Ветки

| Ветка | HEAD | Ahead / behind | Связанный PR | Содержимое / решение | Статус |
|---|---|---:|---|---|---|
| `main` | `461194acbe9a` | — | — | Основная ветка; документы этапов Rival Knight 2–4, общий lifecycle веток и правило прямой работы закреплённых исполнителей включены | **active / canonical** |
| `organizer-ui-workflow-0.4.4` | `7ffe532a9479` | 7 / 256 | [#19](https://github.com/SarvasGD/Projects/pull/19) | Organizer v0.6.0: reconciliation sync, импорт, identity hardening, tests/docs. CI на HEAD прошёл; независимого review submission нет. В проектном регламенте merge заблокирован до review и разбора P0/P1 | **active / review gate** |
| `feature/rkms-visual-bar` | `02eb15c7785617` (+ коммит синхронизации реестров) | 2 / 0 | [#28](https://github.com/SarvasGD/Projects/pull/28) | Rival Knight: ревизия 2 ГДД/ТДД/ТЗ — визуальная планка «не ниже Rival Knights», графический стенд (ТЗ-6) в скоупе прототипа; реестры синхронизированы в этой же ветке | **active / review gate** |
| `feature/aimode-classification-prototype-v0.4.0` | `8fb24561edf8` | 51 / 388 | [#15](https://github.com/SarvasGD/Projects/pull/15), закрыт без merge | Старый Organizer v0.4.0, 14 изменённых путей. Владелец прямо зафиксировал, что PR #15 заменён PR #16 (v0.4.1), который был слит; затем появились v0.4.2/v0.4.3 и текущий PR v0.6.0. Не вливать старый код/документацию повторно | **superseded / ready for deletion** |
| `feature/google-ai-chat-organizer-prototype-gate` | `824f6ca6cd4f` | 45 / 395 | Нет | Старая линия Organizer v0.4.0, 13 изменённых путей. Старые Playwright config/E2E (3 сценария) и старый content.js заменены актуальными smoke/Chromium проверками и последующей реализацией. Не вливать повторно | **superseded / ready for deletion** |
| `feature/prototype-v0.4.1-live-dom-audit` | `d0a83e8e127c` | 0 / 368 | Нет | HEAD полностью позади main; ahead=0, diff по файлам пустой. Уникальной работы нет | **already contained in main / ready for deletion** |
| `probe/edit-access-check` | `32132639cea5` | 3 / 226 | Нет | Три временных probe-коммита для проверки доступа, update и delete. Итоговое дерево совпадает с main (diff по файлам пустой), активной задачи/PR нет | **temporary probe completed / ready for deletion** |

### Завершённые ветки Rival Knight

| Ветка | PR | Merge SHA | Текущее состояние |
|---|---:|---|---|
| `feature/rkms-stage-2-gdd` | [#24](https://github.com/SarvasGD/Projects/pull/24) | `bea3d28669fa540718a6adc9ee7757e894edb1d3` | PR merged. В актуальном списке refs ветка отсутствует |
| `feature/rkms-stage-3-tdd` | [#25](https://github.com/SarvasGD/Projects/pull/25) | `d341fcd92839a9f4b3f7c9759527d799c5b6d3d2` | PR merged после #24. В актуальном списке refs ветка отсутствует |
| `feature/rkms-stage-4-tz` | [#27](https://github.com/SarvasGD/Projects/pull/27) | `5971bf7bc671e76c43360e3354c08be3a47128e6` | PR merged после #25. В актуальном списке refs ветка отсутствует |

Активная ветка проекта: `feature/rkms-visual-bar` — PR #28 (ревизия 2 документов по визуальной планке); в cleanup не входит, удаляется только после merge по подтверждению владельца.

## Pull Requests

| PR | Назначение | Состояние | Проверки / ограничения |
|---|---|---|---|
| [#19](https://github.com/SarvasGD/Projects/pull/19) | Organizer v0.6.0 reconciliation sync | **Open**; head `7ffe532a9479897082892eed5a6109e120a758ad` | Два CI check runs завершились success 08.12.2026: 66/66 DOM tests + Playwright Chromium. Review submissions и review threads отсутствуют. Проектный регламент запрещает merge до фактического независимого adversarial review и устранения P0/P1. Оставить активным |
| [#24](https://github.com/SarvasGD/Projects/pull/24) | Rival Knight Stage 2 — GDD | **Merged** 10.12.2026 | Merge SHA `bea3d28669fa540718a6adc9ee7757e894edb1d3` |
| [#25](https://github.com/SarvasGD/Projects/pull/25) | Rival Knight Stage 3 — TDD | **Merged** 10.12.2026 | Merge SHA `d341fcd92839a9f4b3f7c9759527d799c5b6d3d2`; после #24 |
| [#27](https://github.com/SarvasGD/Projects/pull/27) | Rival Knight Stage 4 — ТЗ | **Merged** 10.12.2026 | Merge SHA `5971bf7bc671e76c43360e3354c08be3a47128e6`; после #25 |
| [#28](https://github.com/SarvasGD/Projects/pull/28) | Rival Knight — визуальная планка, ревизия 2 ГДД/ТДД/ТЗ | **Open**; head `02eb15c77856173829ce90c768a3684d78a1c65a` (+ коммит реестров) | Изменения документальные (3 файла, +37/−21) + синхронизация реестров тем же PR. Для HEAD workflow/check runs не выполнялись. Merge — только после явного подтверждения владельца |

## Группировка по проектам

### Google Search AI Chat Organizer (`Google-Search-AI-Chat-Organizer/`)

Все четыре ветки ниже — исторические рабочие ветки одного и того же проекта Organizer. Названия `aimode-classification`, `prototype-gate`, `live-dom-audit` и `probe/edit-access-check` описывают старые технические задачи/проверки внутри Organizer, а не самостоятельные проекты или отдельные продукты:

- `feature/aimode-classification-prototype-v0.4.0` — старый прототип классификации/версии v0.4.0, superseded.
- `feature/google-ai-chat-organizer-prototype-gate` — старая линия тестового gate/E2E Organizer, superseded.
- `feature/prototype-v0.4.1-live-dom-audit` — проверка живого DOM для Organizer, содержимое уже в main.
- `probe/edit-access-check` — временная проверка GitHub-доступа в рамках работ по Organizer; не отдельный проект.

Единственная активная ветка этого проекта — `organizer-ui-workflow-0.4.4`, связанная с PR #19. Она не входит в список cleanup и должна оставаться открытой до независимого adversarial review и закрытия P0/P1.

### Rival Knight (`Rival Knight Might and Shield/`)

Активная ветка — `feature/rkms-visual-bar` (PR #28): ревизия 2 ГДД/ТДД/ТЗ — визуальная планка «не ниже Rival Knights» и графический стенд ТЗ-6 в скоупе прототипа, плюс синхронизация реестров. Ветки этапов stage-2/3/4 слиты и удалены. Вливание PR #28 — только по подтверждению владельца.

## Решение по cleanup

Четыре ветки со статусом ready for deletion проверены по текущему main, PR, commit graph и итоговому файловому diff. Ни одна не является открытой PR-веткой или заявленной активной зависимостью. Их удаление является следующим штатным шагом cleanup.

**Физически не удалены:** в подключённом GitHub toolset нет delete-branch/delete-ref действия. Чтение GitHub API подтверждает список веток, но доступный fetch — только GET; update_ref умеет перемещать ветку, а не удалять её, поэтому не используется как имитация удаления. Repository setting `delete_branch_on_merge=false`; изменить настройки репозитория через текущий toolset также нельзя. При появлении поддерживаемого удаления удалить четыре refs выше и обновить этот реестр. Не оставлять их как активные рабочие ветки и не создавать новые ветки взамен до реальной необходимости.

## Прочие сведения

- PR #15 закрыт без merge и заменён PR #16; владелец оставил явное подтверждение superseded. PR #16, #17 и #18 слиты в main.
- На merge PR #24/#25/#27 GitHub подтвердил `merged=true`; все три изменения документальные (Markdown). Для их HEAD workflow/check runs не найдено.
- PR #28 открыт 11.12.2026 из ветки `feature/rkms-visual-bar`: 3 документа ревизии 2 (+37/−21) и синхронизация трёх реестров; для HEAD workflow/check runs не выполнялись. Создание PR потребовало повторных попыток из-за 500 на POST /pulls — при повторении ошибки проверить формат head (`owner:branch`).
- Иные доступные отдельные репозитории CV, Hero_Defence, Pixel-Wars и Communication_module ранее были проверены: только main, открытых PR не обнаружено. Эта запись относится к снимку предыдущего аудита и не утверждает свежую ревизию их веток.
- Ahead/behind — вспомогательная метрика. Само по себе большое число behind не решает судьбу ветки; решение основано на актуальной задаче, PR/dependencies и судьбе уникального diff.
