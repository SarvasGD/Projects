# Реестр документации и артефактов

**Срез:** 12.12.2026 (актуализация Organizer file inventory и временно сохранённой regression-ветки). Реестр указывает, где находится источник истины, и не дублирует содержимое проектных документов.

## Общая документация экосистемы

| Артефакт | Статус | Назначение |
|---|---|---|
| `README.md` (корень Projects) | Canonical | Новая общая точка входа и навигация |
| `Meta-Docs/README.md` | Canonical | Индекс общих Meta-Docs и правило их применения |
| `Meta-Docs/PROJECT_REGISTRY.md` | Canonical | Состав проектов, стадии, статусы и точки входа |
| `Meta-Docs/BRANCH_REGISTRY.md` | Canonical | Снимок веток, PR и зависимостей |
| `Meta-Docs/BRANCH_WORKFLOW.md` | Canonical | Обязательный жизненный цикл рабочих веток и правила merge/cleanup |
| `Meta-Docs/ARTIFACT_REGISTRY.md` | Canonical | Карта источников истины и классификация мета-артефактов |
| `Meta-Docs/REPOSITORY_GOVERNANCE.md` | Canonical | Общие правила Git, границы и удаления |
| `Meta-Docs/AI_WORKFLOW.md` | Canonical | Роли и сквозной процесс работы ИИ |
| `Meta-Docs/QA_AND_REVIEW.md` | Canonical | Принципы тестирования, ревью и доказательств |
| `Meta-Docs/Правило ведения внешней памяти.md` | Canonical | Триггеры записи, структура памяти, компактность и маркер синхронизации |
| `Meta-Docs/Практики долгоживущих продуктовых проектов.md` | Supporting | Устойчивые практики фиксации состояния, решений и доказательств |

## Проектные источники истины

| Проект | Canonical | Supporting / Historical / замечания |
|---|---|---|
| ChessKeep | `README.md`; `docs/GDD.md`, `docs/TDD.md`, `docs/IMPLEMENTATION ROADMAP & PROMPTS.md`, `docs/PRODUCT_BACKLOG.md` | `STAGE10_VALIDATION.md`, `STAGE11_VALIDATION.md` — доказательства конкретных этапов. README проекта отсутствует. GDD/TDD не являются Meta и не перемещаются |
| Google Organizer | Корневые `manifest.json` + `content.js` — активная MV3-сборка; `tests/smoke.test.js`, `tests/browser-smoke.cjs` и `tests/fixtures/` — активный regression harness; README, функциональная дорожная карта, архитектура данных/синхронизации, критерии приёмки и инструментарий проверки | `Meta/BRANCH_WORKFLOW.md` — Supporting, ссылка на общий branch lifecycle и review gates; `Meta/Наработки-диалога.md` — Supporting/Historical. `Org - Claude/` — отдельная историческая v0.3.0, не исполняется корневым manifest. `preview.webp` и `preview (1).webp` — два разных бинарных blob (SHA/размеры различаются), поэтому не дубли и сохранены. `feature/google-ai-chat-organizer-prototype-gate` временно удерживается только как источник теста `ordinary Google Search never mounts or hides the organizer history` в `tests/e2e/organizer.spec.js` (URL `/search?q=ordinary-search` без `udm=50`): Organizer не монтируется, штатная история Google остаётся видимой. Этого сценария пока нет в `main` и PR #19; после завершения review PR #19 перенести проверку в актуальный `tests/browser-smoke.cjs`, прогнать browser suite и удалить ветку. Документы/код v0.6.0 и межнейросетевой QA регламент — кандидат PR #19, не часть main до merge |
| Gravity Breach | `README.md`, `docs/GDD.md`, `docs/TECHNICAL_OVERVIEW.md` | `docs/RESEARCH_INDEX.md` — Supporting. README и технический обзор должны обновляться совместно с кодом |
| HDMS | `docs/START_HERE.md`, `docs/PROJECT_GOVERNANCE.md`, `docs/09_roadmap.md`, `docs/04_tech_spec.md`; активный код — `hdms-mvp/` | `08_mcp_workflow.md` — Supporting: краткий workflow исследования/разработки и ссылка на единый lifecycle веток; `05_task_pack.md` — Historical (первоначальный пакет задач); `hdms-prototype/` — не текущая реализация |
| Rival Knight | `README.md`; `Docs/план-проекта.md`, концепт, деконструкция, бриф конкурентов, `Docs/ГДД.md`, `Docs/ТДД.md`, `Docs/ТЗ-прототип.md` | Этапы 2–4 интегрированы в main PR #24/#25/#27 последовательно 10.12.2026; ревизия 2 (визуальная планка «не ниже Rival Knights», стенд ТЗ-6) слита PR #28 11.12.2026 (squash `0e4a7f9d7d22`). Инкремент-спеки `Docs/ТЗ-1-Каркас-и-симуляция.md`, `Docs/ТЗ-6-Графический-стенд.md` — Active: выданы исполнителю 11.12.2026 (PR #29); рабочие задания «рукам», не источник истины (источник — ТЗ-прототип §4). Игровые прототипные изменения ещё впереди |
| Roach Rush | Корневой README; `roach-rush.html`; `docs/Матрица-разработки.md` — единственный план; GDD; `Мета/Правила-работы-с-проектом.md`; `Мета/Реестр-проекта.md` | `roach-arcade/index.html` — старый резервный файл; workspace-архивы ожидают проверки. Проектный реестр прямо запрещает удаление неразобранных файлов |
| CV | Собственный README, `docs/PROJECT_STATE.md`, ROADMAP, ARTIFACT_REGISTER, QA_CHECKLIST, RETROSPECTIVE | Отдельный репозиторий с собственными правилами. В этой работе только read-only аудит |
| Communication Module | README, `content/content.md`, `index.html`, `js/`, parser tests | README описывает только Task 1; будущие функции не считать реализованными |
| Hero Defence | Концепт TD.pdf, ГДД TD.pdf, Карта экранов.pdf | Заметки по TD — Supporting research; статус реализации не установлен |
| Pixel Wars | UX-схема HTML/MHTML и экспортированные assets | Архив UX, не подтверждённый активный продукт |
| GD-Tests | Тематические документы и прототипы внутри подпапок | Исследовательские материалы; классифицировать по конкретной теме |
| IDE / Билд DS | Локальный README, app.py, requirements.txt | Утилита; проектный roadmap не обнаружен |
| Ideas | README и Portfolio-Project-Ideas.md | Supporting/Exploratory; идеи не являются утверждёнными требованиями |
| Агентные задачи | Навыки_для_резюме.txt | Supporting; не самостоятельный продукт |

## Классификация

- **Canonical** — единственный текущий источник истины по своему предмету.
- **Supporting** — дополняет канонический документ, но не заменяет его.
- **Active** — рабочий артефакт незавершённой задачи/этапа.
- **Historical** — полезен для происхождения решений или подтверждения старого состояния.
- **Superseded** — заменён, но может оставаться доступным с указанием актуальной версии.
- **Duplicate** — точная или содержательная копия без самостоятельной ценности; удалять только после проверки ссылок и сохранения ценной информации.
- **Temporary** — временный артефакт с ограниченным сроком жизни.
- **Obsolete** — больше не нужен для работы, но не удаляется автоматически.

## Правило обновления

При изменении проекта обновлять его канонический документ и только затронутые строки этого реестра. Не создавать общий дубликат GDD, TDD или roadmap. Если классификация не подтверждена, использовать Supporting / Historical / статус «требует проверки», а не удалять.
