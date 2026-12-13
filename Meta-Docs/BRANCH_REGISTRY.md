# Реестр веток и Pull Request

**Срез:** 13.12.2026, 19:32 UTC.  
**Репозиторий:** `SarvasGD/Projects` · **main HEAD:** `65766af9ab0b74003cf7765eded39e36ac31bd89`.

## Текущее состояние refs

В GitHub существуют ровно две ветки:

| Ветка | HEAD на момент среза | Назначение | Статус |
|---|---|---|---|
| `main` | `65766af9ab0b74003cf7765eded39e36ac31bd89` | Каноническая ветка всех проектов | **active / canonical** |
| `organizer-ui-workflow-0.4.4` | PR #19, актуальный HEAD сверяется по GitHub | Изолированная итерация Organizer v0.6.0; обязательный независимый review gate | **active / review gate** |

Ветка Organizer — единственная рабочая ветка в репозитории на момент среза. Остальные исторические ветки физически удалены; список и причины — ниже. Проверка branch refs после удаления вернула только `main` и `organizer-ui-workflow-0.4.4`.

## Удалённые ветки — 13.12.2026

Все четыре refs удалены GitHub Actions workflow [cleanup-merged-branches.yml](../.github/workflows/cleanup-merged-branches.yml), run [#49152461098](https://github.com/SarvasGD/Projects/actions/runs/49152461098), статус success.

| Ветка | Последний HEAD | Решение |
|---|---|---|
| `feature/aimode-classification-prototype-v0.4.0` | `8fb24561edf80069e4efff3eaeb609c837b45fec` | Superseded дальнейшей реализацией Organizer; уникального содержимого не осталось |
| `feature/google-ai-chat-organizer-prototype-gate` | `824f6ca6cd4f4a4dc88b517b41f8f73b5351520a` | Уникальный сценарий обычного Google Search перенесён в PR #19 и проходит browser CI |
| `feature/prototype-v0.4.1-live-dom-audit` | `d0a83e8e127ca749fa6a468e794d6135775ecc1e` | Ahead=0, diff пустой; содержимое уже в main |
| `probe/edit-access-check` | `32132639cea5bcaa1fa2af40eafa14b5aa03f661` | Временная проверка доступа; итоговый tree совпадал с main |

## Pull Requests

| PR | Проект / задача | Статус |
|---|---|---|
| [#19](https://github.com/SarvasGD/Projects/pull/19) | Google Search AI Chat Organizer v0.6.0 | **Open**; base актуализирован, CI зелёный, ожидается независимое adversarial review |
| [#24](https://github.com/SarvasGD/Projects/pull/24) | Rival Knight Stage 2 — GDD | **Merged** 10.12.2026 |
| [#25](https://github.com/SarvasGD/Projects/pull/25) | Rival Knight Stage 3 — TDD | **Merged** 10.12.2026 |
| [#27](https://github.com/SarvasGD/Projects/pull/27) | Rival Knight Stage 4 — ТЗ | **Merged** 10.12.2026 |
| [#28](https://github.com/SarvasGD/Projects/pull/28) | Rival Knight — визуальная планка, ревизия 2 ГДД/ТДД/ТЗ | **Merged** 11.12.2026 |
| [#29](https://github.com/SarvasGD/Projects/pull/29) | Rival Knight — выдача инкрементов ТЗ-1/ТЗ-6 исполнителю | **Merged** 10.12.2026 |

PR #15 Organizer закрыт без merge как superseded; дальнейшая линия была продолжена в PR #16 и последующих итерациях. PR #16–18 включены в main.

## Почему ветки накапливались

- Создание refs не требовало специальных админских прав: это обычные Git-ветки, которые может создать любой пользователь с достаточными write permissions. API не хранит доступного нам надёжного поля «кто создал ветку»; авторы коммитов — `SarvasGD`, но это не доказывает, какой чат/процесс создал ref.
- У репозитория было выключено `delete_branch_on_merge`; завершённые и abandoned ветки без merged PR не закрывались автоматически.
- Ранее cleanup workflow удалял только head branches закрытых merged PR, не имел отдельного контролируемого процесса для orphan/superseded refs.

## Предотвращение повторения

- Для закреплённых исполнителей с write-доступом и без обязательного изолированного gate основной режим — прямые логические коммиты в `main` внутри назначенной папки проекта. Это снижает количество ненужных веток.
- Если нужна ветка, создавать одну на связанную итерацию; не создавать отдельную ветку на каждое исправление/файл/сообщение.
- После merge PR head branch автоматически удаляется workflow, если она принадлежит этому репозиторию, не является default/protected и не используется открытым PR.
- Orphan/superseded refs разрешается удалять только по явному allowlist `.github/branch-cleanup.json` с точными name + SHA + reason. Перед удалением workflow повторно проверяет HEAD, защиту и открытые PR; без точного совпадения ref не удаляется.
- Массового удаления по возрасту, префиксу или имени нет. После подтверждённой зачистки список текущих refs перепроверяется, а завершённые разрешения переносятся в историю manifest.
- `delete_branch_on_merge` пока остаётся `false`; workflow обеспечивает аналогичную очистку после merge. Изменить repository setting через доступный connector нельзя.

## Состояние PR #19 и обязательные gates

PR #19 изменяет только 16 файлов Organizer и scoped review-инструкции. Его ветка синхронизируется с текущим `main`; base, ahead/behind, HEAD и CI нужно сверять по текущему PR, а не считать старые SHA постоянными.

В реализации исправлены два выявленных adversarial self-audit риска P1:
1. Обычный Google Search не должен создавать Organizer или скрывать штатную историю — добавлена ранняя AI Mode проверка до сканирования и браузерный regression.
2. Одновременное изменение дерева папок в двух вкладках не должно приводить к потере папок — добавлен Web Locks read-modify-write по актуальному storage и concurrency regression.

Последний подтверждённый PR CI на срезе: [#49153525615](https://github.com/SarvasGD/Projects/actions/runs/49153525615) — 67/67 DOM tests + Playwright Chromium passed. Это не заменяет live Google/Vivaldi smoke и не является независимым AI review.

**PR нельзя сливать до фактического независимого adversarial review, разбора замечаний P0/P1 и CI на окончательном HEAD.** Самопроверка разработчика не считается независимым review. После выполнения gate — merge, проверка содержимого в main и автоматическое удаление head branch.

