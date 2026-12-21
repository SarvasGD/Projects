# Реестр проектов и артефактов

**Срез:** 21.12.2026. Это межпроектная навигация, а не замена каноническим документам проектов. Live refs/CI перепроверяй перед Git-действиями.

**Общий принцип:** Projects включает проекты разных типов — цифровые продукты, игры, инструменты, исследования, стандарты, методики и производственные системы. Не выводи тип проекта из названия или соседства с игровыми каталогами.

| Проект / материал | Расположение | Назначение | Стадия и статус | Точка входа / канонические источники | Текущая работа и важные ограничения |
|---|---|---|---|---|---|
| 3D-Tech / «Всё из кода» | 3D-Tech/ | Методология и производственный процесс code-native создания 3D-контента, генераторов и ассетов | Активный производственный стандарт; внешний ритм МФС внедрён, внутренние ViK render/measure/fix loops сохранены | README; Docs/Стандарт разработки по технологии - Всё из кода.md; Docs/СОСТАВНОЙ ПЛАН ДО ЦЕЛЕВОГО ВИЗУАЛА.md; Реестры.Md | Один work package на сообщение; внутренний цикл доказательной доводки выполняется автономно внутри пакета. Реестр и источники читать адресно; лицензии проверять до применения |
| ChessKeep / Chess+ | Chess+/ChessKeep/ | Тактическая шахматная игра на Godot 4.x | Активная внутренняя разработка; МФС встроен в Governance/Roadmap. Stage 20.6 gameplay/runtime QA — следующий незавершённый подпункт Stage 20; Stage 21 owner acceptance ещё не начат | README; GDD, TDD, IMPLEMENTATION ROADMAP & PROMPTS.md, PRODUCT_BACKLOG.md, PROJECT_GOVERNANCE.md | Roadmap остаётся единственным источником этапов и статусов. Внешнее определение validation MVP предложено, но требует решения владельца; публичное раскрытие по-прежнему запрещено до 100% готовности. PR #31 закрыт без merge; ветка сохранена для traceability |
| Google Search AI Chat Organizer | GS-AI-Chat-Organizer/ | MV3-расширение для истории Google AI Mode | v0.6.1 интегрирована в main через PR #32 (squash merge `79f505dd629fe09fa262126d2804e63ba05ae562`); CI #50809727866 passed: 83/83 DOM + Playwright Chromium. Статус продукта — технический прототип; MVP Gate не пройден | README; корневые manifest.json + content.js; функциональная дорожная карта; архитектура данных/синхронизации; Acceptance Criteria; инструментарий и QA-регламент | Остаётся консолидированный live smoke на полном доступном Google history в целевых браузерах и продуктовые решения из Acceptance Criteria (фильтр/«Не классифицировано», удаление и retention/purge после Google Delete). PR #30 закрыт без merge как superseded, его ветка сохранена для истории. Подробные refs/CI — BRANCH_REGISTRY.md |
| Gravity Survivor: Vertical Breach | Gravity_Breach/ | 2D side-scrolling survivor-like auto-shooter с платформингом | Игровой прототип; МФС встроен в README; формальные MVP acceptance criteria и таблица prompt stages ещё не определены постановщиком; полноценный игровой тест не подтверждён | README; docs/GDD.md; docs/TECHNICAL_OVERVIEW.md; docs/RESEARCH_INDEX.md; index.html | GDD описывает короткую миссию с Core Warden, но не полный проверяемый MVP gate. До серии новых задач постановщик должен определить критерии и компактную таблицу этапов в README; игровые проверки свести в заключительный тест |
| HDMS | HDMS/ | Веб-приложение для моделирования гипотез по колодам Hearthstone | Активная MVP / discovery работа; МФС добавлен в Governance/START_HERE/Roadmap. Текущие P0.1–P0.6 — крупные workstreams, не prompt-stage table; измеримые MVP acceptance criteria и декомпозиция до одного сообщения ожидают постановщика. Deck Lab — часть основного цикла продукта | docs/START_HERE.md; docs/01_vision.md; docs/03_competitor_analysis.md; docs/09_roadmap.md; docs/04_tech_spec.md; hdms-mvp/README.md | Аналоги: HSLab (прямой локальный Deck Lab codebase); MetaStone (исторический desktop GUI, последний upstream commit 2018, прекращение развития подтверждено maintainer в 2020); Spellsource-Server (legacy hosted client/server, collection, Quick Play, matchmaking и CLI; README в 2018 заявлял 100% card coverage, но это self-reported и давно неактуальный snapshot); Spellsource (активный engine/server + CLI matchup simulation, другой основной продукт и неполное official-card coverage по README); Fireplace (Python rules engine, card data до Patch 17.6); SabberStone (engine + AI / prototype GUI, scope Year of the Dragon 2019); Hearthbreaker / HearthShroud и другие HearthSim engines — архивные. Точность и актуальное coverage требуют benchmark. Каталог metadata технически можно импортировать из HearthstoneJSON (collectible subset для deck builder, full cards для tokens), но сами JSON card data указаны как copyrighted by Blizzard; CC0 относится к сайту, не к набору. Не использовать для публичного/коммерческого релиза без legal gate. Не заявлять уникальность A/B simulation |
| Rival Knight: Might and Shield | Rival Knight Might and Shield/ | Мобильная дуэльная игра на мечах и щитах | Этап 4 / документационная ревизия кор-петли; **низкий приоритет владельца от 22.12.2026: работа в свободное время параллельно с другими проектами, без вытеснения HDMS**. GDD/TDD/ТЗ-прототип rev.3 заменили старую реакционную/трёхкнопочную схему. ТЗ-1 требует rebaseline; ТЗ-6 — отдельный графический workstream. AI-video pilot не запускался | README; Docs/план-проекта.md; GDD rev.3; TDD rev.3; ТЗ-прототип rev.3; деконструкция Rival Knights; Meta-Docs/roles/ai_video_producer.md; Docs/Стартовое-сообщение-видеопродюсера.md; Docs/ТЗ-видеопилот-фейк-геймплей.md; Video RK - M&S/README.md | Полный цикл: countdown 3–2–1 → точный tap в скрытый ноль → зелёная зона шкалы → несколько секунд slow-motion aim → расчёт инициативы → первый удар; контакт мгновенный. Нет выбора «Щит / Уворот / Меч». Accepted refs/clips сохранять бинарно в Video RK - M&S/, refs — в его Refs/. Generic image-search slop не использовать. AI-video pipeline отделён от кода/ViK. |
| Roach Rush / «Тараканьи бега» | Тараканьи бега/ | Игровой проект с несколькими режимами и прогрессией | Полноценный игровой прототип; МФС внедрён в Rules/Matrix/README; текущая сборка и browser acceptance по-прежнему требуют live-сверки | README; roach-rush.html; roach-arcade/docs/Матрица-разработки.md; GDD; Мета/Правила-работы-с-проектом.md; Мета/Реестр-проекта.md | Матрица — единственный план/реестр статусов. Исторические архивы не удалять без адресной проверки |
| GD-Tests | Others/GD-Tests/ | Коллекция геймдизайн-исследований, прототипов и тестовых материалов | Исследовательский архив; единая продуктовая стадия неприменима | Тематические документы и прототипы внутри подпапок | Не объединять с отдельными продуктовыми проектами |
| IDE / Билд DS | IDE/Билд DS/ | Вспомогательная утилита с Python-приложением | Состояние разработки отдельно не установлено | README, app.py, requirements.txt | Проектный roadmap не обнаружен |
| Ideas | Ideas/ | Хранилище визуальных и продуктовых идей | Supporting / исследовательские материалы | Ideas/README.md; Portfolio-Project-Ideas.md | Не считать содержимое утверждёнными GDD или задачами |
| Meta-Docs | Meta-Docs/ | Общая организация репозитория, документация и процессы ИИ | Активная система общих правил | README.md — единственный маршрутизатор; AI_WORKFLOW.md §7 — регламент внешней памяти; остальные документы открываются только по триггеру | Все исходные записки, независимо от статуса, остаются в корне Заметки аудитору/; архивов и копий нет; единственная сводка результатов — Заметки аудитору.md |
| Агентные задачи | Агентные задачи/ | Вспомогательные заметки для задач и CV | Supporting; стадия продукта неприменима | Навыки_для_резюме.txt | Не самостоятельный продукт |
| SARVAS CV / Portfolio | SarvasGD/CV | Двуязычный статический сайт-портфолио | Активный отдельный сайт | Собственный README; docs/PROJECT_STATE.md; ROADMAP.md; ARTIFACT_REGISTER.md; QA_CHECKLIST.md | Только аудит и ссылки из этого реестра. Реализацию CV не менять в рамках Projects |
| Hero Defence | SarvasGD/Hero_Defence | Концепт / исследовательский пакет Tower Defense | Концептуальные материалы; реализация не обнаружена в доступном дереве | Концепт TD.pdf; ГДД TD.pdf; Карта экранов.pdf | Не считать наличие доступа подтверждением разрешения на реструктуризацию |
| Pixel Wars | SarvasGD/Pixel-Wars | UX-схема и экспортированные материалы | Архив UX-материалов, не подтверждённый кодовый продукт | UX-схема HTML/MHTML и assets | Не считать активной кодовой разработкой без нового подтверждения |
| Communication Module | SarvasGD/Communication_module | Веб-модуль общения через визуальные плитки и озвучку | Функциональный прототип Task 1 | README; content/content.md; index.html; js/; tests/parser.test.mjs | README описывает только Task 1; будущие функции не считать реализованными |

## 2. Supporting / Historical / Active артефакты и правила чтения

| Проект | Supporting / Historical / Active материалы | Как использовать |
|---|---|---|
| 3D-Tech | Реестры.Md — локальный каталог артефактов; Refs — источники и исследования; профильные ТЗ в Docs | Стандарт и план — основные источники методики. Читай только нужную категорию/маршрут; лицензии проверяй до применения |
| ChessKeep | Отдельные STAGE*_VALIDATION.md, GAME_BALANCE.md и Other.md были консолидированы/удалены в main при обновлении канонических документов; актуальные статусы и evidence по этапам находятся в Roadmap, архитектурные выводы — в TDD | README проекта — точка входа. Текущая Governance закрепляет Roadmap как единственное место статусов; отдельный PROJECT_STATUS.md не создаётся |
| Google Organizer | Корневые manifest.json/content.js и tests — активная сборка; GS-AI-Chat-Organizer/Meta/BRANCH_WORKFLOW.md — локальное уточнение общего Git lifecycle; Meta/Наработки-диалога.md — Supporting/Historical; Org - Claude/ — отдельная историческая реализация v0.3.0 | Вложенная Org - Claude не загружается корневым manifest. preview.webp и preview (1).webp — разные бинарные blob, не удалять как дубликаты. Постоянное хранение recovery-текста после Google Delete остаётся отдельным продуктовыми решением |
| Gravity Breach | docs/RESEARCH_INDEX.md — Supporting | README и TECHNICAL_OVERVIEW обновлять вместе с кодом |
| HDMS | docs/08_mcp_workflow.md — Supporting workflow; docs/05_task_pack.md — Historical initial task pack; hdms-prototype/ — прежняя реализация | Не путать prototype с hdms-mvp |
| Rival Knight | Низкий приоритет владельца; GDD/TDD/ТЗ-прототип rev.3 обновлены, ранее выданные игровые задания должны быть пересинхронизированы; ТЗ-6 остаётся самостоятельным. AI-video role в Meta-Docs/roles, стартовое сообщение — MFS loader, ТЗ ролика обновлено; полный sequence pilot не запущен | Новый gameplay sequence: countdown → hidden-zero tap → green meter → slow-motion aim → initiative → first hit. Папка Video RK - M&S/ и подпапка Refs/. Не использовать generic image-search slop. Замороженное ТЗ зеркального ролика ViK остаётся отдельным до TARGET_MET по ТЗ шлема |
| Roach Rush | roach-arcade/index.html — старый резервный файл; workspace-архивы ожидают проверки | Не удалять неразобранные архивы или резервные копии по одному факту старого timestamp |
| CV | ARTIFACT_REGISTER.md, RETROSPECTIVE и QA_CHECKLIST — собственные реестры/доказательства | Это отдельный репозиторий с собственными правилами |
| Communication Module | Дополнительные функции после Task 1 | Не считать реализованными до обновления собственного README и evidence |
| Hero Defence / Pixel Wars | PDF/UX/экспортированные исследования | Архивные/концептуальные материалы, не автоматический продуктовый backlog |
| GD-Tests / Ideas / IDE / Агентные задачи | Локальные документы соответствующих тематик | Классифицировать только при назначенной задаче; не загружать весь архив для обычной разработки |

## 3. Классификация источников

- **Canonical** — единственный текущий источник истины по своему предмету.
- **Supporting** — дополняет канонический документ, но не заменяет его.
- **Active** — рабочий артефакт незавершённой задачи/этапа.
- **Historical** — полезен для происхождения решений или подтверждения старого состояния.
- **Superseded** — заменён, но может оставаться доступным с указанием актуальной версии.
- **Duplicate** — точная или содержательная копия без самостоятельной ценности; удалять только после проверки ссылок и сохранения ценной информации.
- **Temporary** — временный артефакт с ограниченным сроком жизни.
- **Obsolete** — больше не нужен для работы, но не удаляется автоматически.

## 4. Правило обновления

При изменении проекта обновляй его канонический документ и только затронутые строки этого реестра. Не создавай общий дубликат GDD, TDD или roadmap. Если классификация не подтверждена, используй Supporting / Historical / «требует проверки», а не удаляй.


## 5. Продюсерская диагностика портфеля — 20.12.2026

**Тип записи:** рекомендация ведущего продюсера по итогам первичной диагностики; не является решением владельца о заморозке, закрытии или смене scope проектов.

| Приоритет | Проект / направление | Подтверждённое состояние | Продюсерская оценка и следующий фокус |
|---|---|---|---|
| 1 | Roach Rush | Полноценный игровой прототип; QA Agent-Qwen принят. Сборка 261206-1800 ожидает браузерной приёмки. Автоматическая публикация и постоянный игровой URL не настроены. | **Главный кандидат на быстрый Web MVP.** Минимальный путь: браузерная приёмка актуальной сборки → точечные исправления → воспроизводимая сборка и публикация. Не добавлять рекламу/SDK до soft launch. Отдельно подготовить короткий capture/viral clip после подтверждения ключевого сценария. |
| 2 | ChessKeep | Активная Godot-разработка; этапы локальной функциональной базы в основном реализованы. Остаются внутренняя стабилизация/runtime QA и UX/UI-доработки. GTM Strategy задаёт последовательность подготовки и выпуска; владелец дополнительно подтвердил режим полной конфиденциальности до готовности продукта на 100%. | **Не использовать как showcase и не раскрывать публично до полной готовности.** Не предлагать публичные демо, трейлеры, Steam-страницу, ранний сбор аудитории или иные маркетинговые раскрытия без отдельного разрешения владельца. GTM Strategy обязательна для любых будущих маркетинговых/релизных решений. Продолжать внутреннее производство в рамках утверждённого roadmap. |
| 3 | HDMS | Активный функциональный MVP / discovery; P0 — достоверность симуляции, диагностируемость, воспроизводимые личные сценарии. Обнаружены HSLab, исторический MetaStone, активный Spellsource engine/CLI, Fireplace, SabberStone и несколько архивных simulator engines. | **Сохранить Continue / Discovery, не Scale до доказательства accuracy и repeat usage.** Deck Lab — интегрированный пользовательский цикл HDMS. Не заявлять уникальность симуляции; сравнить engine reuse vs clean-room development после benchmark. Полный landscape — HDMS/docs/03_competitor_analysis.md. |
| 4 | Google Search AI Chat Organizer | v0.6.1 в main через PR #32; CI 83/83 DOM + Playwright Chromium passed. MVP Gate не пройден; остаются live full-history/browser smoke и продуктовые решения. | **Продолжать ограниченно до закрытия MVP Gate.** Google DOM и изменения платформы создают внешний риск; не считать интегрированную версию готовым MVP. Не расширять scope до подтверждения основного сквозного сценария. |
| 5 | Rival Knight: Might and Shield | GDD/TDD/ТЗ кор-прототипа завершены; Stage 4 implementation in progress. Параллельно оформлен отдельный AI-generated fake-gameplay workstream; pilot ещё не запускался. | **Низкоприоритетный параллельный проект по решению владельца (22.12.2026).** Продолжать в свободное время, не отнимая ресурс у HDMS. AI-video — также параллельный workstream: после исследования и Design Brief/Lock pilot должен показать полный цикл от отсчёта до первого удара, а не один короткий action shot. Slow-motion aim длится несколько секунд; контакт мгновенный, hit-stop около 100 ms. Не использовать generic visual slop и не переключаться на Blender/Game Engine fallback. Полный ролик — только после GO. |
| 6 | Gravity Survivor: Vertical Breach | Игровой прототип; изменения движения, группового спавна и босса внесены, полноценный игровой тест не подтверждён. | **Резервный кандидат для короткого плейтеста, не приоритет производства.** Сначала проверить достижимость платформ, боевой темп и финального босса; затем решать Continue / Freeze. |
| 7 | 3D-Tech / «Всё из кода» | Активная методология и производственный процесс code-native создания 3D-контента; стандарт и составной план существуют. | **Производственный актив, а не самостоятельный продуктовый MVP портфеля.** Продолжать развивать только через артефакт, который усиливает конкретный проект/портфолио; не конкурировать за приоритет с быстрым кэшфлоу. |
| 8 | IDE / Билд DS, Ideas и исследовательские материалы | Supporting-направления; единая продуктовая стадия/план не установлены. | **Не ставить в активный производственный приоритет без конкретного денежного или портфельного deliverable.** Сохранять материалы; не удалять и не закрывать автоматически. |

### Предварительный выбор портфельных артефактов

- **Быстрый MVP:** Roach Rush — Web MVP после браузерной приёмки и публикационного контура.
- **Rival Knight: Might and Shield:** low-priority параллельный игровой проект по решению владельца от 22.12.2026. AI-generated fake-gameplay — отдельный производственный поток с полным игровым циклом; не считать ролик реальным билдом, не позиционировать заранее как обязательную showcase-веху.
- **ChessKeep исключён из публичного showcase:** продукт остаётся закрытым до полной готовности (100%) по прямому решению владельца. Не использовать его для раннего продвижения или внешнего показа без нового разрешения.

### Ресурсное решение

До пересмотра приоритетов основной производственный фокус быстрого MVP — Roach Rush. ChessKeep продолжает внутреннее производство по своему roadmap, но полностью исключён из публичной упаковки до 100% готовности. **Rival Knight по прямому решению владельца от 22.12.2026 — низкоприоритетный параллельный проект на свободное время; не вытесняет HDMS.** HDMS и Organizer — поддерживаемые активные проекты с узкими P0-гейтами; Gravity Breach не расширяет scope до контрольного результата.


## 6. Денежные треки — предварительная оценка ведущего продюсера — 20.12.2026

**Тип записи:** рекомендация по итогам Этапа 2; не решение владельца и не подтверждённый прогноз дохода. Основа оценки — базовая загрузка около 4 ч/день, бюджет 0 ₽ и горизонт 1–2 месяца из `portfolio_directives.md`. Оценки трудоёмкости относятся к подготовке ближайшего результата; сроки до первого платежа дополнительно зависят от отклика заказчика/работодателя.

| Приоритет | Трек | Ближайший проверяемый результат | Трудоёмкость подготовки | Ориентир до первого платежа | Уверенность / ограничения |
|---|---|---|---:|---:|---|
| 1 | Персональный оффер Skytec Games | Короткий адресный кейс по уже имеющимся у владельца улучшениям + предложение ограниченного оплачиваемого этапа/тестовой задачи | 8–12 ч (2–3 рабочих дня) | 2–6 недель при заинтересованности; найм и первая зарплата могут занять 6–10+ недель | Средне-низкая: содержание прежних наработок пока не восстановлено из доступной Git/Library-памяти; текущая вакансия Game Designer для Card Heroes показывается агрегаторами, но условия и зарплату нужно подтвердить у работодателя. Не считать старый ориентир 140 тыс. ₽ актуальной ставкой |
| 2 | Адресные отклики на подходящие вакансии | Две версии CV/портфолио: Game Designer (системы, баланс, экономика, LiveOps) и AI Game Prototyper / R&D | 6–10 ч (1,5–2,5 рабочих дня) | Ориентир 4–10+ недель до первой зарплаты | Средняя как канал поиска, но зависит от локации, формата работы и отбора. В срезе 20.12.2026 найдены свежие роли Skytec (Card Heroes), Lesta AI Game Designer, Lesta R&D Game Designer и HyperHug Live Ops; зарплаты большинства не опубликованы, география разная |
| 3 | Продуктовая услуга / freelance-пакет | Упакованный ограниченный оффер: аудит игровых систем/экономики/баланса/монетизации или проектирование отдельной фичи с расчётами и ТЗ | 6–10 ч (1,5–2,5 рабочих дня) | 2–6 недель после адресного поиска клиентов | Средне-низкая: портфельный опыт и кейсы есть; нужен список достижимых клиентов и канал контакта. Не делать крупные бесплатные аудиты |
| 4 | Продажа готового актива | Подготовленный к передаче пакет конкретного неприоритетного продукта/прототипа с правами и ограничениями | 20–40 ч (5–10 рабочих дней) | 1–4+ месяца | Низкая на горизонте 1–2 месяцев; зависит от уникальности актива и найденного покупателя. Не выставлять ChessKeep и не раскрывать закрытые проекты |
| 5 | Издатель / инвестор | Питч-дек, билд/ролик, финансовая и продуктовая гипотеза | 30–60 ч (2–4 недели) | 1–3+ месяца до решения; получение денег не гарантировано | Низкая как личный денежный трек: финансирование обычно направлено на продукт/команду, а не на личный ежемесячный доход владельца |
| 6 | Платформенный релиз и собственная выручка | Для Roach Rush — браузерная приёмка, публикация и проверка первых каналов привлечения | 20–40 ч (5–10 рабочих дней), предварительно | Первые измеримые данные — 2–6 недель; существенная выручка в течение 1–2 месяцев не подтверждена | Низкая как быстрый кэшфлоу. Web-first не требует платы за магазин; Steam Direct — $100 за продукт, Google Play — $25 разово, Apple Developer Program — $99 в год, поэтому новые магазинные релизы конфликтуют с бюджетом 0 ₽ без уже оплаченных аккаунтов |

### Рекомендованная последовательность

1. **Основной быстрый денежный тест:** адресный оффер Skytec по уже подготовленным владельцем улучшениям. Сначала короткий teaser и разговор об оплачиваемом scope; не отправлять целиком ценную проработку и не выполнять большой бесплатный тест без заранее согласованных объёма, результата, сроков и прав использования.
2. **Параллельная страховка:** адресные отклики на подходящие Game Designer / AI Game Prototyper / R&D-вакансии, в первую очередь Skytec и Lesta; международные удалённые вакансии проверять отдельно по стране допуска, языку и требованиям к движку/LiveOps.
3. **Второй независимый канал:** ограниченная freelance-услуга на базе существующих кейсов. Не превращать её в большой агентский бизнес или новый продукт.
4. Продажи активов, издательское финансирование и платформенную монетизацию считать среднесрочными треками, а не основанием ожидать личный доход 150 тыс. ₽ net/мес в ближайшие 1–2 месяца.

**Открытая зависимость:** прежние конкретные материалы владельца по улучшению игр Skytec пока не найдены в доступных результатах Git/Library-поиска. Это не опровергает их наличие; до получения самих материалов оценка точечного оффера остаётся предварительной. Новые идеи владельца должны быть добавлены в сравнение до окончательного перераспределения ресурсов.

## 7. Проверка коммерческого потенциала HDMS — 21.12.2026

**Тип записи:** предварительная продюсерская оценка по прямому вопросу владельца; не подтверждённый прогноз дохода и не изменение продуктовых требований. Под HSDW в данном обсуждении интерпретирован текущий проект HDMS (Hearthstone Deck Matchup Simulator), поскольку его назначение совпадает с описанным владельцем сценарием.

### Продуктовая гипотеза

У владельца есть сильный founder-problem fit: он сам регулярно собирает Hearthstone-колоды, подбирает карты, изучает гайды и играет, чтобы проверять гипотезы; HDMS потенциально может сократить эту петлю до контролируемого «изменил 1–3 карты → запустил серию симуляций → сравнил с baseline → изучил журнал и winlines».

**Главная ценность для пользователя:** не ещё один deck tracker и не база статистики сыгранных матчей, а рабочая лаборатория контрфактических гипотез о колодах и матчапах. HSReplay / Firestone помогают анализировать реальные записанные матчи и мету; HDMS должен доказывать, что он быстрее и прозрачнее отвечает на вопрос «что изменится, если я изменю колоду / пакет карт / план?». Это позиционирование — гипотеза, а не утверждение об отсутствии у конкурентов любых похожих возможностей.

### Рынок и конкуренция

- Hearthstone сохраняет активное соревновательное сообщество; у HSReplay и Firestone уже есть большая аудитория, реальные игровые данные, deck tools, replay/tracker и подписные модели.
- Найден прямой source-code competitor [Hearthstone Lab](https://github.com/JSLEEKR/hearthstone-lab). README заявляет 7,800+ карт, builder, AI/MCTS, tournaments и optimizer; код действительно содержит engine, card handlers, match event log и тесты общих механик. Source audit подтверждает реализованный optimizer замен карт, но web routes ограничивают evaluations примерно 30 матчами; некоторые ошибки baseline/candidate/final loops подавляются через broad except, а корейский regex parser может превращать неизвестный непустой текст в buff 0/0. Полнота всех 7,800+ карт и статистическая надёжность optimizer не доказаны. В истории репозитория 122 commits; последний code push API — 28.03.2026. В просмотренных метаданных нет лицензии или подтверждённого hosted service. **Функционально перекрывает значительную часть HDMS; не доказано, что надёжно закрывает всю задачу.** Подробная таблица и source audit — [HDMS/docs/03_competitor_analysis.md](../HDMS/docs/03_competitor_analysis.md).
- Более широкий поиск обнаружил не только HSLab: [MetaStone](https://github.com/demilich1/metastone) был полноценным desktop GUI tool для deck building, AI playtesting и simulation; последний upstream commit был в 2018 году, а maintainer подтвердил прекращение развития в 2020. Ещё прямее исторический продуктовый precedent — [Spellsource-Server](https://github.com/Boso101/Spellsource-Server): README 2018 года описывает hosted client/server, collection, Quick Play vs AI, matchmaking и CLI simulator, заявляя 100% card coverage (self-reported, с багами); сейчас это неактуальный snapshot, последняя активность master — 2018. [Spellsource](https://github.com/hiddenswitch/Spellsource) активно развивается и содержит CLI matchup simulator, принимающий Hearthstone deck strings, плюс engine/server and AI trainer, но нынешний основной продукт — community-authored game, README указывает 230 official collectible cards not implemented, а private submodules ограничивают проверку coverage. [Fireplace](https://github.com/jleclanche/fireplace) — Python rules engine/library, а не готовый Deck Lab, видимое coverage до Patch 17.6; [SabberStone](https://github.com/HearthSim/Sabberstone) — engine/AI/GUI prototype с заявленным 98% Year of the Dragon coverage в 2019. Добавлены узкие Mulligan/draw simulators and tournament optimizers. Engine reuse / hybrid стоит проверить до решения строить весь rules engine с нуля. Полный source comparison — [HDMS/docs/03_competitor_analysis.md](../HDMS/docs/03_competitor_analysis.md).
- Нельзя продолжать называть HDMS «единственным matchup simulator» без дальнейшего регулярного competitive scan.
- **Смежный продуктовый аналог, не прямой конкурент Hearthstone:** [Gundambay Battle Lab](https://www.gundambay.com/battle-lab) для другой карточной игры показывает понятную freemium-лестницу: бесплатный headline matchup result; Patreon unlocks turn-by-turn board/tactical analytics, meta sweep и optimizer для card swaps. Это полезный UX/монетизационный референс для HDMS, но не подтверждение спроса именно среди Hearthstone-игроков и не доказательство точности его симулятора.
- Не использовать данные Firestone / HSReplay, их выгрузки или статистику без разрешения и прав. Не строить продукт на парсинге закрытых интерфейсов или обходе ограничений. Использовать официально доступные данные карт и собственные воспроизводимые тесты; лицензию каждого источника проверять отдельно.

### Главный риск продукта

**Доверие к симуляции — центральная ценность и главный P0-риск.** Текущая модель — приближённая, с неполным покрытием механик, эвристическим AI и ограниченной историей партий. Если эффект карты, порядок триггеров или стратегия поведения смоделированы неверно, аккуратный интерфейс и большие выборки не превращают результат в надёжное преимущество.

Текущая цель Roadmap P0.4 — полное покрытие механик всех карт в поддерживаемых Constructed-форматах — остаётся большой, фактически открытой исследовательско-инженерной задачей. Её нельзя выдавать за быстрый финиш или маскировать процентом покрытия. До выполнения проверки результат должен маркироваться как **model-based estimate** для явно перечисленного поддерживаемого набора карт/механик, с предупреждениями об unsupported effects и воспроизводимым seed.

### Рекомендация: не замораживать, но сузить коммерческий эксперимент

Не пытаться сразу закончить весь Hearthstone rules engine и не запускать подписку до подтверждения доверия/повторного использования. Сначала доказать ценность для ограниченного набора реальных пользовательских задач.

| Пакет | Проверяемый результат | Трудоёмкость | Срок при 4 ч/день | Уверенность / границы |
|---|---|---:|---:|---|
| H0 — личные сценарии | Зафиксировать 3–5 гипотез, которые владелец регулярно проверяет вручную; для каждой — исходная колода, оппонент, изменяемый пакет и ожидаемый ответ | 4–6 ч | 1–2 рабочих дня | Высокая ценность для discovery; ещё не доказывает чужой спрос |
| H1 — ограниченный benchmark | Выбрать один формат (первично Standard), небольшой набор архетипов/карт и ручные контрольные сценарии, где ожидаемый результат известен | 6–10 ч | 2–3 рабочих дня | Нужен до интерпретации winrate |
| H2 — узкий vertical slice | Прогнать реальные сценарии в текущем HDMS; закрыть критические browser blockers; сравнить baseline с изменением 1–3 карт; показать версию модели, seed, полный существенный event log и список unsupported effects | 20–40 ч | 5–10 рабочих дней | Предварительная оценка; зависит от состояния кода и того, какие P0 уже реально закрыты. Это не полная карточная физика |
| H3 — проверка повторного использования | Дать slice 5–10 активным игрокам; наблюдать, могут ли они самостоятельно провести эксперимент и возвращаются ли для второй/третьей гипотезы | 8–16 ч активной работы | 2–4 рабочих дня плюс календарное ожидание обратной связи | Повторный сценарий важнее похвалы после первого показа |
| H4 — платёжная проверка | Проверить готовность платить только после успешного повторного использования: интервью/предзаказ/малый ручной premium-тест без сложной инфраструктуры | 4–8 ч | 1–2 рабочих дня плюс ожидание ответов | Не выбирать цену до фактического сигнала спроса |

**Суммарный ориентир до первой обоснованной продуктовой/платёжной оценки:** примерно 42–80 ч активной работы (11–20 рабочих дней при 4 ч/день), ориентировочно 3–5 календарных недель с учётом набора тестеров и ожидания обратной связи. Полная модель всех карт, стабильный коммерческий сервис и существенная выручка в этот срок не входят.

- **Deck Lab — часть HDMS, не отдельный продукт:** конструктор, baseline/variant comparison, матрица матчапов, журнал и аналитика должны образовывать единый повторяемый пользовательский цикл.

### Решение по портфелю

- **Continue / Discovery:** сохранить HDMS как серьёзную продуктовую возможность с сильным личным use case.
- **Не Scale пока:** не расширять cloud, аккаунты, PWA-магазины, community и рекламные каналы, пока accuracy + repeat usage не доказаны.
- **Не обещать доход:** пока нет подтверждённых повторных пользователей и оплаты, нельзя считать HDMS быстрым денежным результатом на горизонте 1–2 месяцев.
- **Следующий рабочий шаг:** провести H0 — превратить собственную практику проверки колод владельца в 3–5 повторяемых сценариев и сопоставить их с уже существующими возможностями HDMS. Канонический технический backlog остаётся в HDMS/docs/09_roadmap.md; этот раздел реестра фиксирует только портфельную оценку.



## 8. Space Troopers TD — предварительное обнаружение кандидата — 21.12.2026

**Тип записи:** предварительная инвентаризация по старому portfolio file и сообщению владельца. Не подтверждённая оценка качества, текущего состояния или дохода.

### Что известно
- Владелец подтверждает, что полностью владеет правами на проект.
- По словам владельца, исходные GDD и UX/UI были лично разработаны до использования AI; есть последующие предложения по улучшению из Qwen-чатов, которые владелец может экспортировать.
- Сохранённая версия портфолио содержит запись **Space Troopers TD**: мобильный Tower Defence, F2P, закрытый фриланс-проект, март–май 2023, около 3 месяцев, роль Middle Game Designer.
- Portfolio source links: [Figma design](https://www.figma.com/design/LX4cIfxOoTxcEBkOGlJK7y/TD?node-id=0-1&t=s5MAKppESIkrTz5R-1) and [GDD / TD concept](https://docs.google.com/document/d/1VXB_CSk9pX4kH3MNsXvesLedxv2Vi4UkAuqtZI-u5CI/edit).
- GitHub repository scan did not find a Space Troopers project folder / repository under the accessible SarvasGD projects. The linked Figma and Google Docs could not be opened by current connected viewers. Their actual contents, state and quality are therefore not audited here.
- Qwen improvement chats are not yet imported; until exported and reviewed they remain unknown, not project facts.

### Initial producer assessment
Space Troopers is a **potential reactivation / repackaging candidate**, not yet an active development project. It may have a shorter preproduction path than a new idea because the owner says original game design and UX/UI exist and rights are owned. But no decision to revive, rebuild or sell should be made before reviewing the source GDD, Figma and Qwen improvement set.

### Next evidence package
1. Owner-provided export of the original GDD / TD concept.
2. Figma screens / prototype / PDF export or screenshots with enough context to inspect the full user flow.
3. Qwen conversation exports containing improvements; mark proposals separately from original owner design and accepted decisions.
4. Any available game build, art package, source repository or contract / rights evidence only if relevant; owner’s rights statement is recorded as an owner assertion.

### Decision gate
After ingesting these sources, perform a concise audit: original product loop, tower/unit/enemy systems, progression, economy / monetization, UX/UI completeness, prototype status, reusable assets, missing implementation, differentiation, potential revival / asset sale / portfolio use, and estimated time to first testable artifact. Until then keep status **Discovery — source material pending**, do not allocate production resources or present the project as ready for launch.

### Additional Library inventory check — 21.12.2026

A current Library search also surfaced a native image named **«Космические десантники: битва у башни.png»** (PNG, 2.65 MB, modified 28.08.2026). Its visible content has a SPACE TROOPERS TD title, sci-fi tower-defence scene, soldiers and turrets. This is a potential existing project visual artefact, **not yet an approved canonical art reference**: provenance, whether it is AI-generated / concept / cover art, relationship to the original GDD and owner acceptance have not been verified. Do not import it into Git or use it as final game art until it is inspected in context and accepted.

The same search surfaced multiple generic Markdown/TXT exports modified 31.08–03.09.2026 and a Qwen system-slice export dated 03.09.2026. Their file contents could not be read by the current Files reader, and materialization returned "no authorized raw-byte materialization path"; exact Space Troopers ownership/subject association therefore remains unverified. Do not infer their content from names or timestamps. The original Google Doc and Figma links also remain inaccessible through the current viewer.



## 9. Применение Метода фиксированного старта (МФС) — 21.12.2026

**Назначение:** короткая межпроектная карта согласования процессов. Подробный стандарт единственный: [AI_WORKFLOW.md §3 и §3.1](AI_WORKFLOW.md). Локальные документы ниже только уточняют проектную специфику и не копируют общий регламент.

| Проект | Где внедрён / как применяется | Что осталось постановщику до следующей серии задач |
|---|---|---|
| ChessKeep | `PROJECT_GOVERNANCE.md` и `IMPLEMENTATION ROADMAP & PROMPTS.md`; Roadmap содержит этапы 1–21, Stage 20/21 остаются завершающей QA/runtime-приёмкой | Продолжить со Stage 20.6; не смешивать завершение Stage 20/21 с ещё не утверждённым владельцем общим внешним validation-MVP |
| HDMS | `PROJECT_GOVERNANCE.md`, `START_HERE.md`, `09_roadmap.md`; специализированный Qwen reverse-engineering → independent controller сохранён как исследовательский контур | Формализовать измеримые MVP acceptance criteria и разбить P0 workstreams на одно-сообщенческие prompt stages; P0.4 full card mechanics нельзя ставить одной задачей |
| Rival Knight | `Docs/план-проекта.md`; core-prototype scope и AI-video pipeline разделены | Для следующих ТЗ-пакетов дробить работу на prompt stages; текущие критерии кор-прототипа брать из `ТЗ-прототип.md` §4, не называть его автоматически полным MVP |
| Roach Rush | `Мета/Правила-работы-с-проектом.md`, `roach-arcade/docs/Матрица-разработки.md`, README; Матрица остаётся одним планом | Перед следующей серией делегирования определить проверяемые Web MVP criteria и добавить prompt-таблицу прямо в Матрицу; накопленные browser checks свести в один acceptance gate |
| Gravity Breach | README; one-file HTML5 Canvas prototype; no separate Roadmap added | По GDD определить проверяемый target milestone/acceptance и заполнить короткую prompt-таблицу в README; затем один consolidated gameplay smoke |
| 3D-Tech / ViK | README, Standard и composite visual plan; MFS управляет внешним ритмом, ViK render/measure/fix loop выполняется внутри одного work package | Не дробить один внутренний рендер/замер на ходы владельца; завершать пакет TARGET_MET либо честным PARTIAL/BLOCKED/STALLED/NOT_VERIFIED |

Процессные изменения не означают, что продуктовые критерии уже выполнены: таблица отделяет внедрение МФС от продуктового состояния. Исторические результаты и тесты не переписываются задним числом; будущие проверки собираются в заключительные этапы, кроме доказательных циклов, являющихся содержанием специализированной задачи.

