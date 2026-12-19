# ChessKeep

**Проект:** тактическая шахматная игра на Godot 4.x / GDScript. Текущие технические платформы — Windows/Steam, Android и Web/HTML5.

## Точка входа

1. Общие правила: `Meta-Docs/README.md` → `Meta-Docs/AI_WORKFLOW.md`.
2. Роли, полномочия и общая организация работы: [`docs/PROJECT_GOVERNANCE.md`](docs/PROJECT_GOVERNANCE.md).
3. Проектирование продукта, UX-потоков, визуального направления, макетов и контроль качества: [`docs/PRODUCT_DESIGN_PIPELINE.md`](docs/PRODUCT_DESIGN_PIPELINE.md).
4. Этапы 1–21, статусы и единственный актуальный следующий шаг: [`docs/IMPLEMENTATION ROADMAP & PROMPTS.md`](docs/IMPLEMENTATION%20ROADMAP%20%26%20PROMPTS.md), таблица в начале документа.
5. Игровые правила и UX: [`docs/GDD.md`](docs/GDD.md).
6. Архитектура, технические контракты и схемы данных: [`docs/TDD.md`](docs/TDD.md).
7. Будущие функции: [`docs/PRODUCT_BACKLOG.md`](docs/PRODUCT_BACKLOG.md).
8. Анализ игровых референсов: [`docs/GAME_REFERENCES.md`](docs/GAME_REFERENCES.md).
9. Бренд, аудитория, выпуск, монетизация и продвижение: [`docs/GTM-STRATEGY.md`](docs/GTM-STRATEGY.md).

## Роли

- **Продюсер / геймдизайнер:** видение, GDD/TDD, планирование, задачи кодовым исполнителям, контроль результата и синхронизация документов. Не подменяет программиста.
- **Кодовый исполнитель:** реализует назначенный scope, читает только указанные разделы и прямые зависимости, возвращает commit, пути, проверки и остаточные риски.
- **Владелец:** принимает продуктовые решения и проводит крупную внешнюю приёмку.

## Маршрутизация по типам задач

| Задача | Читать | Основные подсистемы кода |
|---|---|---|
| Игровые правила, режимы, разведка, баланс | GDD: профильные разделы | `src/core/`, `src/ai/` в рамках назначенного scope |
| Шахматный движок и состояние матча | GDD + TDD §1 | `BoardModel`, `SetupEngine`, `BattleEngine`, `CollisionResolver`, `GameStateMachine`, `WinConditionEvaluator` |
| AI и пресеты | GDD §6 + TDD §§2.1, 3 | `ChessAI`, `BotDirector`, `TargetProvider`, `data/bot_presets.json` |
| Книга Построений / CK1 | TDD §2.2 | `DeckStorage`, `DeckBuilderView`, `MatchScreen`, `SetupEngine` |
| Профиль / локальная Осада | GDD §4.1 + TDD §4.1 | `ProfileManager`, `SiegeStorage`, `TargetProvider`, `SiegeModeView`, `MatchScreen` |
| Запуск режимов матча | TDD §2.3 | `MatchLaunchRequest`, экраны меню/тренировки/осады, `MatchScreen` |
| Адаптивность, аннотации, звук | GDD (UX по задаче) + TDD §§4.2–4.3 | `src/ui/*`, `ResponsiveLayout`, `BoardView2D`, `SoundManager` |
| 2D/3D, шейдеры, рендер | TDD §§4.5–4.7 | `BoardView2D`, `BoardView3D`, `BoardContainer`, `src/visual/shaders/` |
| Экспорт и платформы | TDD §4.4 + критерии Roadmap | `project.godot`, `export_presets.cfg`, профильные export scripts |
| Анализ игр и механик | GAME_REFERENCES | Без изменения кода до формализации решения в GDD |
| Маркетинг / запуск / бренд | GTM-STRATEGY | Без изменения кода, пока отдельное решение не внесено в GDD/Backlog |

Не читать всю документацию и все каталоги исходников «на всякий случай». Открывать только назначенный этап Roadmap, релевантные разделы и прямые зависимости. Не читать соседние проекты.

## Документирование этапов

- Не создавать отдельные `STAGE*_VALIDATION.md`, `STAGE*_REPORT.md`, `STAGE*_AUDIT.md`, handoff-файлы или временные отчёты по каждому этапу.
- Scope, критерии, зависимости и промт исполнителю находятся в соответствующей записи Roadmap.
- Статус, commit, проверка и следующий шаг заносятся в одну строку этого этапа в статусной таблице Roadmap. Отдельный `PROJECT_STATUS.md` не нужен.
- Игровые требования обновляются в GDD, технические контракты — в TDD, будущие идеи — в Backlog, референсы и сравнение игровых механик — в GAME_REFERENCES, коммерческая стратегия — в GTM.
- После каждого этапа Roadmap обновляется всегда; тематические документы — только когда меняется их содержание. Не дублировать один статус в README, GDD, TDD и отдельных отчётах.

## Границы продукта

- Локальный MVP офлайн-first; текущая Осада использует явно обозначенные AI-крепости.
- Online PvP, backend, реальные крепости игроков, matchmaking, серверная проверка и античит — обязательная будущая фаза, но не блокируют локальный MVP.
- В базовом «Порядке» сохраняется ручное управление во время шахматной партии; авто-бой относится только к отдельной идее/режиму из Backlog.