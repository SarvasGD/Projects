# Реестр веток и Pull Request

**Срез:** 13.12.2026, 19:23 UTC. **Репозиторий:** SarvasGD/Projects.  
**Main SHA на момент среза:** `09854bbc3c74af0e6f9ed260e31245aafeda9094`.

## Текущее состояние

- В GitHub осталось ровно **2 refs**: `main` и `organizer-ui-workflow-0.4.4`.
- Четыре исторические ветки Organizer физически удалены GitHub Actions workflow `cleanup-merged-branches.yml`, run [#49152461098](https://github.com/SarvasGD/Projects/actions/runs/49152461098) — success.
- Единственная рабочая ветка — `organizer-ui-workflow-0.4.4`, открытый PR #19. Она не попадает под orphan cleanup; после merge будет удалена cleanup workflow.
- PR #19 повторно синхронизирован с актуальным main: merge-base = `09854bbc3c74af0e6f9ed260e31245aafeda9094`, compare = 20 ahead / 0 behind. Все новые изменения main между merge-base `c0bd929c91ed4a78b7d6a5ad1ce4c1833b04abf3` и текущим main проверены: изменения относятся к cleanup workflow/manifest и ChessKeep; пересечений с 16 файлами PR нет.
- CI для кода PR до последней синхронизации: 67/67 DOM + Playwright Chromium, push run [#49151936851](https://github.com/SarvasGD/Projects/actions/runs/49151936851) и PR run [#49151942712](https://github.com/SarvasGD/Projects/actions/runs/49151942712) — success. После merge-base commit `3d9034376d7f` повторный PR CI выполняется; его результат должен быть привязан к актуальному HEAD.
- Независимое review submission на PR #19 отсутствует. Internal adversarial audit выявил и исправил P1 межвкладочной перезаписи дерева папок; независимую проверку этим не заменяем.
- Repository setting `delete_branch_on_merge=false`; это компенсируется активной cleanup Action. Вручную менять настройку через этот connector нельзя, потому что он не предоставляет update-repository-settings.

## Текущие ветки

| Ветка | HEAD | Ahead / behind | Связанный PR | Содержимое / решение | Статус |
|---|---|---:|---|---|---|
| `main` | `09854bbc3c74` | — | — | Каноническая ветка. Все проекты обновляются здесь по умолчанию, если нет изоляции или обязательного gate | **active / canonical** |
| `organizer-ui-workflow-0.4.4` | `3d9034376d7f` | 20 / 0 | [#19](https://github.com/SarvasGD/Projects/pull/19) | Organizer v0.6.0: reconciliation, importer, ordinary-search guard, сериализация folder updates между вкладками; тесты и документы. Latest main — first parent. Требуется latest-head CI + независимый adversarial review | **active / review gate** |

## Удалённые ветки (13.12.2026)

| Ветка | Последний HEAD | Причина | Подтверждение |
|---|---|---|---|
| `feature/aimode-classification-prototype-v0.4.0` | `8fb24561edf8` | Superseded дальнейшей реализацией Organizer; уникального содержимого нет | Deleted by Actions run #49152461098 |
| `feature/google-ai-chat-organizer-prototype-gate` | `824f6ca6cd4f` | Уникальный ordinary Google Search negative browser test перенесён в PR #19 и проходит CI | Deleted by Actions run #49152461098 |
| `feature/prototype-v0.4.1-live-dom-audit` | `d0a83e8e127c` | HEAD уже был предком main; diff пустой | Deleted by Actions run #49152461098 |
| `probe/edit-access-check` | `32132639cea5` | Временная проверка доступа; итоговый tree совпадал с main | Deleted by Actions run #49152461098 |

## Pull Requests

| PR | Назначение | Состояние | Проверки / ограничения |
|---|---|---|---|
| [#19](https://github.com/SarvasGD/Projects/pull/19) | Organizer v0.6.0 reconciliation sync | **Open** | Latest source CI pending after sync to main. Previous exact product head: 67/67 DOM + Playwright success in push + PR. No independent review submission/threads. Project QA gate remains mandatory: independent second-AI adversarial review, P0/P1 closure, fresh CI at latest head. |
| [#24](https://github.com/SarvasGD/Projects/pull/24) | Rival Knight Stage 2 — GDD | **Merged** 10.12.2026 | Merge SHA `bea3d28669fa540718a6adc9ee7757e894edb1d3` |
| [#25](https://github.com/SarvasGD/Projects/pull/25) | Rival Knight Stage 3 — TDD | **Merged** 10.12.2026 | Merge SHA `d341fcd92839a9f4b3f7c9759527d799c5b6d3d2`; после #24 |
| [#27](https://github.com/SarvasGD/Projects/pull/27) | Rival Knight Stage 4 — ТЗ | **Merged** 10.12.2026 | Merge SHA `5971bf7bc671e76c43360e3354c08be3a47128e6`; после #25 |
| [#28](https://github.com/SarvasGD/Projects/pull/28) | Rival Knight — визуальная планка, ревизия 2 ГДД/ТДД/ТЗ | **Merged** 11.12.2026 | Squash-merge SHA `0e4a7f9d7d22bf8173e3de87b8b41e4d8884eb5a` |
| [#29](https://github.com/SarvasGD/Projects/pull/29) | Rival Knight — выдача инкрементов ТЗ-1/ТЗ-6 исполнителю | **Merged 10.12.2026** | Merge SHA `ad5965fd2312600efb92db4fc1c31558d5c4c29d` |

## Группировка по проектам

### Google Search AI Chat Organizer

Все четыре удалённые исторические refs относятся к одному проекту Organizer, а не к четырём самостоятельным проектам. Единственная активная ветка этого проекта — `organizer-ui-workflow-0.4.4` для PR #19. Удалённые refs не содержат незакрытых зависимостей.

### Rival Knight

PR #29 (ветка `feature/rkms-tz-specs`) уже merged; ref отсутствует. Активная работа исполнителя проходит отдельно в рамках Stage 4 и его собственных PR.

## Решение по cleanup

- Все четыре исторические ветки выше **физически удалены**, не просто помечены готовыми.
- После merge любого PR workflow удаляет его head branch, только если branch принадлежит этому репозиторию, PR действительно merged, branch не является default и не используется открытым PR.
- Для orphan/superseded refs применяется только явный allowlist `.github/branch-cleanup.json` с точным именем, SHA и причиной. Workflow перед delete повторно проверяет совпадение SHA, отсутствие открытого PR и отсутствие branch protection.
- Не используется массовое удаление по возрасту/префиксу/названию. Manifest очищается от исполненных разрешений после подтверждённого удаления.
- Основной способ не накапливать ветки — не создавать их рутинно: закреплённые исполнители работают в main внутри назначенного проекта, если есть write permission и отсутствует отдельный review gate. В веточном режиме одна ветка на одну итерацию; после merge — автоудаление.

### Завершённые ветки Rival Knight

| Ветка | PR | Merge SHA | Текущее состояние |
|---|---:|---|---|
| `feature/rkms-stage-2-gdd` | [#24](https://github.com/SarvasGD/Projects/pull/24) | `bea3d28669fa540718a6adc9ee7757e894edb1d3` | PR merged 10.12.2026. В актуальном списке refs ветка отсутствует |
| `feature/rkms-stage-3-tdd` | [#25](https://github.com/SarvasGD/Projects/pull/25) | `d341fcd92839a9f4b3f7c9759527d799c5b6d3d2` | PR merged 10.12.2026 после #24. В актуальном списке refs ветка отсутствует |
| `feature/rkms-stage-4-tz` | [#27](https://github.com/SarvasGD/Projects/pull/27) | `5971bf7bc671e76c43360e3354c08be3a47128e6` | PR merged 10.12.2026 после #25. В актуальном списке refs ветка отсутствует |
| `feature/rkms-visual-bar` | [#28](https://github.com/SarvasGD/Projects/pull/28) | `0e4a7f9d7d22bf8173e3de87b8b41e4d8884eb5a` | PR merged (squash) 11.12.2026 по явному подтверждению владельца. В актуальном списке refs ветка отсутствует (проверено 11.12.2026) |

После merge PR #29 ветка `feature/rkms-tz-specs` отсутствует в refs; в текущем срезе отдельная активная ветка Rival Knight не зарегистрирована.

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

PR #29 (`feature/rkms-tz-specs`) уже merged; ref ветки отсутствует. Активной ветки Rival Knight в текущем списке refs нет. Этап 4 (реализация кор-прототипа) продолжается по выданным инкрементам ТЗ-1 «Каркас и симуляция» и ТЗ-6 «Графический стенд планки»; ожидаются рабочие ветки исполнителя `feature/proto-1` и `feature/proto-6` с PR на приёмку Продюсеру по чек-листам ТЗ-прототип §4. Ревизия 2 слита PR #28 11.12.2026; `feature/rkms-visual-bar`, ветки stage-2/3/4 и `feature/rkms-tz-specs` после merge отсутствуют в refs.

## Решение по cleanup

Три ветки со статусом ready for deletion проверены по текущему main, PR, commit graph и итоговому файловому diff: `feature/aimode-classification-prototype-v0.4.0`, `feature/prototype-v0.4.1-live-dom-audit`, `probe/edit-access-check`. Они не являются открытыми PR-ветками или активными зависимостями; уникальной полезной работы в них не осталось. Четвёртая историческая ветка Organizer — `feature/google-ai-chat-organizer-prototype-gate` — **не кандидат на удаление сейчас**: она временно retained для переноса одного отрицательного E2E-сценария обычного Google Search после review PR #19. Слитые ветки Rival Knight (stage-2/3/4, visual-bar, tz-specs) в refs отсутствуют и в cleanup не нуждаются.

**Физически не удалены:** в подключённом GitHub toolset нет delete-branch/delete-ref действия. Чтение GitHub API подтверждает список веток, но доступный fetch — только GET; update_ref умеет перемещать ветку, а не удалять её, поэтому не используется как имитация удаления. Repository setting `delete_branch_on_merge=false`; изменить настройки репозитория через текущий toolset также нельзя. После безопасного переноса и успешной проверки уникального теста удалить retained-ветку `feature/google-ai-chat-organizer-prototype-gate`; три перечисленные выше ветки можно удалить отдельно уже сейчас через GitHub UI или другой авторизованный инструмент. После каждого фактического удаления повторно проверить refs и обновить этот реестр. Не оставлять их как активные рабочие ветки и не создавать новые ветки взамен до реальной необходимости.

## Прочие сведения

- PR #15 закрыт без merge и заменён PR #16; владелец оставил явное подтверждение superseded. PR #16, #17 и #18 слиты в main.
- На merge PR #24/#25/#27 GitHub подтвердил `merged=true`; все три изменения документальные (Markdown). Для их HEAD workflow/check runs не найдено.
- PR #28 влит 11.12.2026 squash-merge (`0e4a7f9d7d22bf8173e3de87b8b41e4d8884eb5a`) по явному подтверждению владельца («вливай»). До влития содержал 3 документа ревизии 2 (+37/−21) и синхронизацию трёх реестров; создание PR потребовало повторных попыток из-за 500 на POST /pulls — при повторении ошибки проверить формат head (`owner:branch`). После merge ветка `feature/rkms-visual-bar` из refs исчезла (в сверке списка веток 11.12.2026 не значится).
- PR #29 создан 11.12.2026 с head в формате `owner:branch` — создан с первой попытки; практика подтверждена.
- Иные доступные отдельные репозитории CV, Hero_Defence, Pixel-Wars и Communication_module ранее были проверены: только main, открытых PR не обнаружено. Эта запись относится к снимку предыдущего аудита и не утверждает свежую ревизию их веток.
- Ahead/behind — вспомогательная метрика. Само по себе большое число behind не решает судьбу ветки; решение основано на актуальной задаче, PR/dependencies и судьбе уникального diff.
