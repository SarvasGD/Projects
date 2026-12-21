# 03 — Анализ конкурентов и что копировать

> **Обновление после обнаружения Hearthstone Lab (21.12.2026):** прежние claims об уникальности matchup simulation устарели и ниже пересмотрены. Подробный source-level comparison, ограничения HSLab и новая продуктовая позиция — в разделе [Актуализация: Hearthstone Lab](#актуализация-hearthstone-lab--прямое-пересечение-с-hdms-21-декабря-2026).

## Сравнение: функции × сервисы

**Легенда:** 🟢 есть / 🔴 нет / 🟡 частично.

> **Граница таблицы:** это исходная матрица текущих tracker / replay / analytics-продуктов, а не полный реестр симуляторов. Красный статус A/B в колонках HDT / HSReplay / Firestone / FindStone / hearthstone-oracle означает отсутствие произвольной полноценной симуляции матча именно в этих инструментах; он не означает, что других симуляторов нет. Прямые и исторические аналоги — HSLab, MetaStone, Spellsource — и движки Fireplace разобраны ниже.

| Функция ↕▾ | HDMS ↕▾ | HDT ↕▾ | HSReplay ↕▾ | Firestone ↕▾ | FindStone ↕▾ | hearthstone-oracle ↕▾ |
|---|---|---|---|---|---|---|
| −Импорт колоды по deck-коду | 🟢 | 🟢 | 🟢 | 🟢 | 🟢 | 🟢 |
| −Просмотр карт (ru + en) | 🟢 | 🟢 | 🟢 | 🟢 | 🟢 | 🟢 |
| −Визуальный конструктор с картинками карт | 🟢 | 🟡 | 🟡 | 🟢 | 🟢 | 🔴 |
| −Мана-кривая с визуализацией | 🟢 | 🟢 | 🟢 | 🟢 | 🟢 | 🟡 |
| −Импорт/экспорт deck-кода | 🟢 | 🟢 | 🟢 | 🟢 | 🟢 | 🟢 |
| −Сохранение истории тестов | 🟢 | 🟢 (запись игр) | 🟢 | 🟢 | 🔴 | 🔴 |
| −**Симуляция matchup A vs B (winrate)** | 🟢 | 🔴 | 🔴 | 🔴 | 🔴 | 🔴 |
| −**Средний ход победы** | 🟢 | 🔴 | 🔴 | 🔴 | 🔴 | 🔴 |
| −**Средний HP на победе** | 🟢 | 🔴 | 🔴 | 🔴 | 🔴 | 🔴 |
| −Winlines (лог по ходам симуляции) | 🟢 | 🟡 (запись своих игр) | 🟡 (replay реальных игр) | 🟡 (replay реальных игр) | 🔴 | 🔴 |
| −**Быстрый цикл «правка → тест → дельта»** | 🟢 | 🔴 | 🔴 | 🔴 | 🔴 | 🔴 |
| −Офлайн-режим | 🟢 | 🟢 | 🔴 | 🟢 | 🟢 | 🟢 |
| −Мобильная версия | 🟢 (PWA) | 🔴 | 🟡 (веб) | 🔴 | 🟢 (iOS) | 🔴 |
| −Overlay в игре | 🔴 | 🟢 | 🟢 | 🟢 | 🔴 | 🔴 |
| −Статистика реальных игр (миллионы матчей) | 🔴 | 🟢 | 🟢 | 🟢 | 🔴 | 🔴 |
⚙

## Итоговый вывод

1. Базовая таблица выше — сравнительный срез от 16 ноября 2026 года; после обнаружения HSLab её нельзя считать исчерпывающей.
2. **Симуляция A/B не является уникальной по факту наличия:** обнаружен публичный GitHub-проект Hearthstone Lab, автор которого заявляет deck builder и полноценный игровой simulator.
3. Hearthstone Lab по верхнеуровневому списку функций шире текущего HDMS: у него заявлены база 7 800+ карт, manual/auto deck builder, AI/MCTS, турниры, meta-builder и card optimizer. В коде также есть движок, отдельные обработчики карт и event log.
4. Однако его заявление о полном покрытии не доказано. В spell parser используются регулярные выражения по корейскому тексту карт; некоторые неизвестные тексты сводятся к заглушечному buff 0/0. Есть ручные card handlers и тесты механик, но не обнаружено независимого benchmark всех карт и взаимодействий.
5. У HDMS остаётся отличающийся фокус на сравнении версий колоды, A/B и multi-deck Matrix, истории собственных гипотез и быстрых повторных экспериментах. Но наличие card optimizer в HSLab означает, что нельзя объявлять сам принцип «замена карты → повторная симуляция» уникальным.
6. У HSLab не найдено публичного hosted-продукта / страницы запуска для игроков: README описывает локальный FastAPI dashboard на localhost. В GitHub API отсутствует объявленная лицензия; не копировать исходный код без отдельного разрешения.
7. **Решение по продукту:** не пытаться выигрывать количеством фич. HDMS должен доказывать точность и прозрачность модели, удобство и скорость пользовательского цикла, воспроизводимость и качество объяснения результата. Для этого нужен собственный benchmark.
8. Не объявлять HSLab «полным движком» без проверки и не объявлять HDMS «единственным симулятором». Подробный source-level разбор ниже.

---

## «Что скопировать» — расширение таблицы сравнения

**Легенда:** 🟢 есть / 🔴 нет / 🟡 есть у нескольких, выбрать один лучший.

| Функция ↕▾ | HDT ↕▾ | Firestone ↕▾ | FindStone ↕▾ | hearthstone-oracle ↕▾ | HSReplay ↕▾ | Fireplace / Metastone ↕▾ | Комментарий ↕▾ |
|---|---|---|---|---|---|---|---|
| −Плагинная архитектура | 🟢 | 🔴 | 🔴 | 🔴 | 🔴 | 🔴 | Только HDT. Безальтернативный лидер. |
| −Визуальный конструктор с картинками | 🔴 | 🟢 | 🟡 | 🔴 | 🔴 | 🔴 | 🟡 Firestone vs FindStone. Оба достойны, выбрать один: Firestone — читаемость; FindStone — счётчик слотов. |
| −Мана-кривая с визуализацией | 🟡 | 🟡 | 🟡 | 🔴 | 🟡 | 🔴 | 🟡 HDT / Firestone / FindStone / HSReplay. Копировать один самый чистый. |
| −Сбор статистики от пользователей | 🟡 | 🔴 | 🔴 | 🔴 | 🟡 | 🔴 | 🟡 HDT vs HSReplay. Выбрать один подход. |
| −Движок эффектов / event resolution | 🔴 | 🔴 | 🔴 | 🔴 | 🔴 | 🟢 | Engine-level reference: Fireplace (Python DSL) и MetaStone (historical GUI engine); Spellsource — active multi-module engine/server/CLI; HSLab — local app with parser + card handlers. Сравнивать поведение и tests, не копировать код без лицензии. |
| −LLM-ассистент анализа архетипа | 🔴 | 🔴 | 🔴 | 🟢 | 🔴 | 🔴 | Только oracle. |
| −UI-паттерны Hearthstone | 🔴 | 🟡 | 🟡 | 🔴 | 🟡 | 🔴 | 🟡 Firestone / FindStone / HSReplay. Выбрать один референс. |
⚙

---

## Что копировать у самой Hearthstone

**Не нужно.** Другие сервисы (HSReplay, Firestone, FindStone) уже скопировали UI-паттерны Hearthstone. Достаточно взять их интерфейсы — это быстрее и юридически безопаснее.

**Изображения карт:** HearthstoneJSON документирует отдельный Image API и пишет, что API можно использовать без ограничений, отдельно прося избегать прямого embedding на high-traffic sites и обращаться к проекту при commercial use. При этом страница API также содержит disclaimer, что card data принадлежат Blizzard. Это полезный технический источник, но для монетизируемого HDMS следует получить письменное разъяснение HearthSim по коммерческому использованию и отдельно проверить права на underlying Blizzard artwork. Не трактовать CC0 сайта как универсальную лицензию на card art. Звуки и анимации не копировать.

---

## Reverse engineering: инструменты и метод

Screenshot-to-code и Anima полезны только как вспомогательный способ получить черновую вёрстку из изображения. Они не раскрывают поведение, DOM, сетевые запросы, состояние интерфейса и правила игры. Не использовать сгенерированную по скриншоту разметку как готовую спецификацию.

Основной порядок исследования:
1. Browser DevTools — DOM, computed styles, accessibility, responsive viewports, события и Network.
2. Playwright + Trace Viewer — повторяемые пользовательские сценарии, screenshots, DOM snapshots, console и network traces.
3. Chrome DevTools Recorder — быстрая запись и повторение действий для последующей автоматизации.
4. OBS Studio — ручная видеозапись динамических состояний и взаимодействий, которые не передать одним скриншотом.
5. mitmproxy / mitmweb — только дополнительный инструмент, когда DevTools недостаточно для разрешённого анализа сетевого обмена.
6. Fireplace / Metastone и другие open-source реализации — технические reference по структуре игровых эффектов; проверять лицензии перед повторным использованием кода.

Подробный протокол, чек-лист скриншотов/видео, роли ChatGPT и владельца, методика анализа карточных механик и нескольких winlines описаны в [REVERSE_ENGINEERING_PLAN.md](./REVERSE_ENGINEERING_PLAN.md).

**Важно:** сравниваем доступное поведение и пользовательские сценарии. Не обходим логины, платный доступ, DRM, античит и технические ограничения; не копируем чужой закрытый код, графику и тексты.

---

## Пакет деконструкции

Семь UI/аналитических функций распределять по проверенным источникам только после сравнения сценариев. Для симуляционного ядра не назначать один основной донор заранее: сравнить Fireplace, MetaStone/Spellsource и HSLab по event model, action resolution, card-effect coverage, AI, deterministic seeds и тестам. MetaStone — исторический, Spellsource — активный форк/ветка со своим game server и CLI; это разные уровни зрелости и назначения. Первичная деконструкция, независимая проверка и clean-room-разработка разделены на три контура.

Актуальное ТЗ, назначение доноров, шаблоны спецификаций и протокол третьего агента находятся в [ТЗ первичной деконструкции](../реверс/01_QWEN_REVERSE_TZ.md) и [ТЗ независимого контроля](../контроль/01_CHATGPT_REVIEW_TZ.md). Этот пакет имеет приоритет над прежними общими рекомендациями по распределению ролей в REVERSE_ENGINEERING_PLAN.md.

## Актуализация анализа на 16 ноября 2026

### Как читать колонку HDMS

Таблица выше сформирована как продуктовый сравнительный анализ и включает целевые возможности HDMS. Зелёная отметка не означает, что функция полностью готова, прошла acceptance и подтверждена в пользовательском сценарии. Текущий статус кода описан отдельно в [02_feature_list.md](./02_feature_list.md), фактическая архитектура — в [04_tech_spec.md](./04_tech_spec.md).

В текущем MVP:
- A vs B симуляция работает в локальном запуске владельца, но модель предварительная;
- Matrix API и вычислительная функция существуют, но пользовательский ввод Matrix требовал исправления и должен проверяться в браузере;
- Winlines представлены тремя отобранными примерами, а не библиотекой всех партий;
- журналы игр урезаны и не позволяют восстановить полный матч;
- текущий WinPath — пять эвристических групп, а не распознавание самостоятельных линий;
- реальная статистика миллионов матчей не собирается.

### Что нужно изучить в конкурентах для следующей версии

| Референс | Исследовать детально | Результат для HDMS |
|---|---|---|
| HSReplay | Каталог колод, фильтры, matchup views, переходы от архетипа к конкретной деке | Информационная архитектура Meta и deck analytics |
| HSGuru | Объяснение метрик, sample size, классификация архетипов и ограничения выборок | Честная интерпретация статистики и неопределённости |
| Blizzard Deck Builder | Импорт, поиск, фильтры, кривая, формат и правила колоды | Удобный deck input и builder |
| Firestone / FindStone | Карточные слоты, редактор, визуальная плотность, drag-and-drop, мобильные состояния | Сценарии конструктора и редактирования |
| Hearthstone Deck Tracker | История, replay, детализация матчей | Представление полной истории боя; не переносить игровую интеграцию в ранний HDMS |
| Fireplace / Metastone | Структура эффектов, игровые события, разрешение взаимодействий | Технические гипотезы для симуляционного ядра, не UX-копирование |

### Evidence-first reverse engineering

Для каждого изучаемого сценария нужно фиксировать цель пользователя, начальное состояние, шаги, ответ интерфейса, network request/response (без секретов), ошибки, время ожидания и вывод для HDMS. Одного главного скриншота мало для понимания интерактивного поведения.

Обязательные потоки для первичного сравнения:
1. Импорт deck-кода и открытие состава колоды.
2. Поиск/фильтры и добавление/удаление карт.
3. Просмотр matchup-результата и раскрытие подробностей.
4. Матрица: добавление колод, изменение порядка, запуск и открытие ячейки.
5. История и просмотр отдельного матча.
6. Мобильная версия ключевых сценариев.

Для механик карточной игры нужен отдельный evidence log и воспроизводимый тест. Скриншот интерфейса конкурента не является доказательством корректности конкретного игрового правила.



---

## Актуализация: Hearthstone Lab — прямое пересечение с HDMS (21 декабря 2026)

### Что обнаружено

[JSLEEKR/hearthstone-lab](https://github.com/JSLEEKR/hearthstone-lab) — публичный исходный репозиторий с описанием "Hearthstone deck building & simulation laboratory". Это **не подтверждённый hosted SaaS-сервис**, а приложение, которое README предлагает запустить локально: Python 3.11+, FastAPI/Jinja2, SQLite/PostgreSQL, HTMX/Alpine.js; стандартный адрес — localhost:8000.

README самого проекта заявляет:
- 7 800+ collectible cards, английские и корейские названия;
- фильтрацию по классу, стоимости, редкости, типу, расширению и формату;
- manual deck builder, auto deck generation, правила колоды, mana curve, deckstring import/export;
- simulator с боевыми keyword, Battlecry / Deathrattle, secrets, hero powers;
- Greedy AI + Monte Carlo Tree Search (MCTS);
- card database sync из HearthstoneJSON и Blizzard API;
- web dashboard для Card DB, Deck Builder и Simulation.

Это заявления автора проекта. Нельзя считать их независимым доказательством корректности всей карточной базы или полного rules coverage.

### Сравнение HDMS и Hearthstone Lab

| Возможность | HDMS — текущее направление | Hearthstone Lab — состояние по README / исходникам | Вывод |
|---|---|---|---|
| Карточная база | Card DB для поддерживаемого scope; фактическое покрытие и версии данных требуют проверки | README заявляет 7 800+ collectible cards, EN/KR | HSLab заявляет более широкую базу; независимая полнота не подтверждена |
| Deck builder | Встроенный ручной Builder, поиск/добавление карт, импорт/экспорт deckstring | Manual builder + auto deck generation; deckstring import/export | HSLab шире по заявленным возможностям конструктора |
| Matchup A vs B | Основной сценарий: моделирование колод, результат winrate и аналитика | Присутствует run_match / simulator, CLI и web API | Прямое функциональное пересечение; HDMS больше не может называть себя единственным |
| Multi-deck Matrix | Специальный 2–8-deck Matrix workflow | Есть bulk simulation / tournaments; эквивалентная интерактивная NxN Matrix в просмотренных источниках не подтверждена | Возможный UX-edge HDMS, требует сравнения работающего UI |
| AI оппонента | Эвристическое поведение в упрощённой модели | RuleBasedAI, ScoreBasedAI, MCTSAI | HSLab заявляет и реализует более широкий набор AI-стратегий |
| Card optimizer | HDMS позволяет вручную менять колоду и сравнивать baseline/variant; полноценная автооптимизация — не подтверждена | CardDeckOptimizer: baseline runs, поиск кандидатов, симуляция замен и итоговая оценка | HSLab перекрывает/расширяет эту гипотезу на уровне исходного кода |
| Tournament / Meta tools | Не являются центральным текущим MVP | В исходниках есть tournament / meta-builder / optimizer routes | HSLab шире по набору инженерных модулей |
| Event log / replay | В текущей спецификации HDMS журнал партии ограничен и не является полной replay-системой | Есть GameEventLog и события матча (mulligan, draw, play, turn start/end, game over) | HSLab показывает более глубокую инфраструктуру логирования; качество/полнота replay не подтверждены |
| Winlines / стратегические линии | Текущая классификация WinPath — грубая эвристика; библиотека реальных линий и ablation-анализ ещё не реализованы | Есть event log отдельных партий; автоматическое распознавание независимых стратегических winlines не доказано | Ни одному из проектов пока нельзя приписать полноценную доказанную winline analytics |
| Game rules engine | Сознательно model-based / неполная модель; P0.4 — цель расширения правил | Автор заявляет full engine; видны GameEngine, spell parser, ручные card handlers, тесты общих механик | По амбиции и поверхности HSLab шире; по точности всех карт доказательств недостаточно |
| Язык / locale | Проект ориентирован на RU/EN сценарий владельца; покрытие механик зависит от фактических card data | README указывает English/Korean names; API default region — kr; parser содержит regex-паттерны по корейскому тексту | Для RU/EN-текста и региона нужно отдельно проверять корректность парсинга HSLab |
| Доступность для пользователя | HDMS также находится в разработке; актуальный публичный deployment не подтверждён этим анализом | README описывает локальный запуск; публичный hosted URL / product page в репозитории не обнаружены | Наличие исходников не означает доступный массовый сервис |
| Автотесты / CI | Свои тесты и P0 проверки ведутся по roadmap | Есть 30+ test files; test_simulator_full.py покрывает ряд общих механик; workflow/CI в просмотренном дереве не обнаружен | Наличие тестов подтверждено; полный coverage / непрерывная проверка не подтверждены |
| Лицензия / reuse | HDMS контролируется владельцем | В GitHub repo metadata license=null; LICENSE-файл не найден | Не копировать код и не переносить исходники без письменного разрешения / лицензии |

### Source-level проверки HSLab

Проверены не только README, но и фактические файлы:
- [src/simulator/engine.py](https://github.com/JSLEEKR/hearthstone-lab/blob/main/src/simulator/engine.py) — игровой цикл, призыв существ, эффекты, боевые триггеры.
- [src/simulator/spell_parser.py](https://github.com/JSLEEKR/hearthstone-lab/blob/main/src/simulator/spell_parser.py) — parsing card text.
- [src/simulator/card_handlers.py](https://github.com/JSLEEKR/hearthstone-lab/blob/main/src/simulator/card_handlers.py) — ручные обработчики отдельных карт / Titan handlers.
- [src/simulator/match.py](https://github.com/JSLEEKR/hearthstone-lab/blob/main/src/simulator/match.py) — запуск партий, mulligan, turn loop and event logging.
- [src/simulator/ai.py](https://github.com/JSLEEKR/hearthstone-lab/blob/main/src/simulator/ai.py) — RuleBasedAI, ScoreBasedAI, MCTSAI.
- [src/deckbuilder/card_optimizer.py](https://github.com/JSLEEKR/hearthstone-lab/blob/main/src/deckbuilder/card_optimizer.py) — подбор замен карт по baseline и повторным симуляциям.
- [tests/test_simulator_full.py](https://github.com/JSLEEKR/hearthstone-lab/blob/main/tests/test_simulator_full.py) — тесты типовых mechanics и запуска матча.
- [docs/mechanics_definition.md](https://github.com/JSLEEKR/hearthstone-lab/blob/main/docs/mechanics_definition.md) — реестр keywords и числа карт с соответствующими tag.

**Критический риск точности:** spell parser ориентирован на корейский текст (в комментариях и patterns используются корейские формулировки). В конце parser есть универсальные fallbacks: неизвестный непустой текст длиннее пяти символов преобразуется в `buff 0/0`; наличие числа в незнакомом тексте также может породить такой buff вместо статуса "unsupported". Это может давать ложно-успешную обработку вместо явного сигнала о неподдерживаемой механике. В GameEngine есть и отдельные упрощённые fallback implementations, например generic fallback для неизвестного Titan.

**Дополнительная проверка конкурентной фичи optimizer:** это не только маркетинговое описание — файл `src/deckbuilder/card_optimizer.py` действительно выполняет baseline matches с card tracking, вычисляет underperformers, отбирает до 15 замен-кандидатов на карту и валидирует замену отдельными симуляциями. Затем выводит новую деку и сравнение. Это прямо перекрывает гипотезу HDMS о «заменить карты → посмотреть дельту». Но реализация имеет важные ограничения:
- constructor по умолчанию использует 50 games/evaluation; web routes передают только 30 games/evaluation;
- кандидаты проверяются на заданном наборе противников с небольшой выборкой; production-grade валидация статистических допущений не проводилась;
- standard simulation endpoint по умолчанию запускает 10 matches и ограничивает запрос 100; tournament route ограничивает число matches per pair 100;
- несколько baseline / candidate / final loops подавляют широкие исключения через `except Exception: pass`, из-за чего фактический размер выборки может незаметно стать меньше, но aggregate winrate/report всё равно возвращается;
- порог 90% one-tailed (z=1.28) и небольшие выборки не доказывают устойчивость общего deck optimizer. Требуется проверка sample size, paired seeds, uncertainty intervals, opponent distribution и multiple comparisons.

Итого: у HSLab действительно есть реализованный optimizer замен карт, но это не доказывает достоверность статистических рекомендаций.

**Следствие:** HSLab не может считаться полностью достоверной симуляцией всех 7 800+ карт только на основании списка данных, keyword registry и количества файлов тестов. Для такого утверждения нужны per-card coverage, event-order / interaction tests, regressions на реальные deck scenarios, differential tests относительно правил Hearthstone и явный отчёт unsupported effects. В этой проверке полный pytest suite и production deployment не запускались; вывод относится к структуре исходников и опубликованным метаданным на 21.12.2026.

### Репозиторий и зрелость

По GitHub API на 21.12.2026:
- repository создан 25.03.2026;
- последний code push, который виден API, — 28.03.2026; последний commit — `7f6f14459d6b3dec3156bbc902447c8d0023614a` (overlay UI fix);
- 122 commits in repository history; last code push 28.03.2026. Public adoption signals appear limited, but GitHub page and API counters differed during this review, so no exact stars/forks count is used as a decision metric;
- нет homepage / Pages / опубликованного release в просмотренных сведениях;
- repository metadata не содержит признанной лицензии; LICENSE path отсутствует;
- в дереве `.github/workflows` не обнаружен CI workflow.

Эти метрики не доказывают низкое качество или отсутствие пользователей, но не дают оснований считать HSLab коммерчески зрелым и массово принятым продуктом. Последняя дата push также не равна дате последнего редактирования README или metadata.

### Что это означает для HDMS

**Hearthstone Lab функционально перекрывает значительную часть текущего HDMS и местами заявляет / реализует более широкий набор функций.** Это нужно признать. Но это не равнозначно доказательству, что он полностью закрывает потребность владельца или предоставляет точные результаты.

HDMS не должен конкурировать слоганом «у нас тоже есть симуляция, но только мы её умеем». Его проверяемая ценность должна быть:
1. быстрый и удобный внутри одного приложения цикл проверки собственной гипотезы;
2. честное отображение точности и границ модели;
3. воспроизводимость: версии card data, model version, seed, противники, параметры и история;
4. понятная разница baseline/variant и объяснение, за счёт каких событий изменился результат;
5. покрытие механик и локализация, соответствующие реальным пользователям.

Deck Lab — часть HDMS, которая объединяет builder, эксперимент и аналитику, а не отдельный продукт. Его ценность — в качестве единого цикла, не в самом названии.

### Следующий конкурентный тест

До любых сильных сравнительных claims провести clean-room benchmark:
- выбрать 3–5 воспроизводимых deck matchup scenarios в Standard;
- зафиксировать deck codes, card data version, seed, AI settings и ожидаемые контрольные события;
- прогнать их в HDMS и HSLab только если оба приложения доступны и запускаются без нарушения лицензий;
- сравнить обработку конкретных карточных эффектов, target selection, event order, death resolution, random effects and outcome distribution;
- отдельно проверить unsupported-effect handling;
- сохранить raw logs and a small set of minimal regression fixtures.

Не копировать код HSLab и не включать его в HDMS до выяснения прав. Использовать только собственные clean-room specifications derived from observed behaviour and public game rules.

**Продюсерский вывод:** HDMS продолжает разработку / discovery, но не Scale по функции "matchup simulation" как таковой. Главный следующий P0 — доверие к результату и интегрированный пользовательский цикл. HSLab необходимо отслеживать как прямой source-code competitor; его техническое качество остаётся непроверенным.


---

## Другие симуляторы и движки Hearthstone — 21 декабря 2026

**Ключевой ответ:** да, другие симуляторы существовали и существуют. Неверно говорить «других Hearthstone simulator вообще нет». При этом важно различать готовый пользовательский инструмент проверки собственных колод, историческое desktop-приложение, движок правил, CLI-симулятор и сборщик статистики уже сыгранных партий.

### Сравнение по назначению и близости к пользовательской задаче HDMS

| Продукт / проект | Категория | Что реально умеет / заявляет | Состояние и ограничения на 21.12.2026 | Близость к HDMS |
|---|---|---|---|---|
| [Hearthstone Lab](https://github.com/JSLEEKR/hearthstone-lab) | Локальное web-приложение / Deck Lab | Builder, 7 800+ card DB claim; manual/auto deck building; A/B matches, Rule/Score/MCTS AI, event log; tournaments/meta tools; реализованный card optimizer baseline → underperformers → candidates → replacement simulations | 122 commits; последний code push 28.03.2026. FastAPI dashboard запускается локально. Standard simulation endpoint default 10 / hard cap 100 matches; optimizer routes pass 30 games per evaluation; optimizer core default 50. Korean regex parser may map unknown text to buff 0/0. Baseline/optimizer loops swallow exceptions with `except: pass`; no recognised licence. Full rules accuracy unproven | **Очень высокая.** Самый близкий функциональный аналог по workflow. Не доказано, что результат надёжен, что card optimizer statistically robust or that all 7 800+ cards work correctly. |
| [MetaStone](https://github.com/demilich1/metastone) | Полноценный desktop GUI simulator | Автор описывал инструмент для card-value analysis, deck building и performance evaluation; custom cards; старые сборки позволяли строить колоды, играть против AI, запускать Simulation Mode / массовые матчи и анализировать win/loss; существовал sandbox | Последний commit upstream — 17.08.2018. В 2020 maintainer прямо сообщил, что проект не будет дальше развиваться и многие расширения / mechanics отсутствуют. README сам отмечал, что наиболее продвинутый AI сильно уступает человеку и нужны новые тесты. Card pool / mechanics не соответствуют современному Standard | **Очень высокая историческая.** Практически тот же продуктовый замысел, но устаревший и неподдерживаемый. Доказывает, что сама идея не новая. |
| [Spellsource](https://github.com/hiddenswitch/Spellsource) — active branch | Активный game server + engine + developer tooling | Java engine, multiplayer server, web/Unity client ecosystem, Python CLI spellsource simulate. CLI принимает Hearthstone deck codes / community deck strings, наборы колод, AI behaviours, число игр и mirror option; возвращает winrate и игровые статистики. Есть trainer с matchup sampling, seed control и side-swapped games для оценки AI/feature variants | Активная разработка: последний push 20.12.2026. Текущий README позиционирует продукт как community-authored card game. Он говорит о 230 unimplemented official collectible cards; report path не найден в публичном дереве, private submodules ограничивают проверку фактического покрытия. CLI/developer workflow не равен готовому пользователю Deck Lab; локальная сборка требует Java, Docker, Node, backend, database/cache and client services | **Высокая технологическая; средняя продуктовая.** Реальная matchup simulation есть, не только декларация. Нужен benchmark именно на актуальных official Standard decks и проверка card coverage / клиентского UX. |
| [Fireplace](https://github.com/jleclanche/fireplace) | Python rules-engine / simulator library | Реализация игрового движка на Python; declarative DSL для карточных эффектов. Есть Kettle server и Joust web interface | AGPL-3.0; последний code push API — 19.12.2025. README прямо указывает обновление до Patch 17.6.0.53261 и 100% перечисленных карт / наборов вплоть до Ashes of Outland; это сильное покрытие своего периода, но не современный Standard. Сам Fireplace — библиотека/engine, не Deck Lab | **Высокая техническая; низкая продуктовая.** Ценный reference / потенциальная engine база, но нужен отдельный frontend и актуализация карт. |
| [Hearthstone AI in MetaStone](https://github.com/ails-lab/hearthstone_ai) | Research fork / AI agents | MCTSxgb, MCTSPruningNets, MCTSxgbPruningNets поверх MetaStone | Последний специфичный commit — 05.05.2022; fork опирается на старый MetaStone, JDK 8 и устаревшие ML dependencies | **Средняя техническая.** Интересно для AI search, не готовый пользовательский продукт. |
| [SabberStone](https://github.com/HearthSim/Sabberstone) | C#/.NET game engine + AI simulation / prototype GUI | Engine, card tests, BasicAI, console tests; GUI allowed different decks to play against one another with different strategies. README claimed 98% of Standard card implementation for Year of the Dragon as of 23.07.2019 | 1,213 commits; repository page still describes 2019 card scope and deprecated GUI being reworked to Unity client/server. AGPL-3.0. Strong historic implementation/test reference, not up-to-date 2026 Standard | **Высокая техническая; средняя историческая продуктовая.** Worth comparing mechanics/event model, but requires card coverage update and license review |
| [Hearthbreaker](https://github.com/danielyule/hearthbreaker) | Python simulator for ML / data mining | Simulator of matches for learning/search and game analysis; console interface | Official HearthSim list says most cards implemented up to Blackrock Mountain and project no longer maintained; last commit 28.04.2018. | **Средняя исследовательская; низкая актуальная продуктовая.** Legacy source only |
| [HearthShroud](https://github.com/thomaseding/hearthshroud) | Haskell card-game engine / console UI | Hearthstone engine library with playable console UI | Official HearthSim list marks it no longer maintained; last commit 27.03.2019. No evidence of modern card coverage or user-facing deck laboratory | **Низкая/средняя техническая.** Historical rules-engine reference |
| [Другие архивные HearthSim engines](https://hearthsim.info/simulators/) | Soot, Brazier, HearthSim simulator | Historic engine experiments in Clojure/C, Java/JSON and Java imperative simulator | The official HearthSim simulator index marks Soot, Brazier and HearthSim as no longer maintained. | **Низкая.** Useful as historical evidence of a longstanding simulation ecosystem, not current product options |
| [Hearthstone Mulligan Simulator](https://github.com/starfi5h/Hearthstone-Mulligan-Sim) | Web sandbox для стартовой руки и ранней игры | Импорт deckstring, mulligan, симуляция добора и mana curve, ручной draw / Discover / Dredge / play actions, success counters | README прямо говорит, что автоматический эффект срабатывает только у некоторых карт; остальные эффекты пользователь запускает вручную. Нет полноценного engine matchup A/B. | **Средняя по одному важному сценарию.** Полезный пример UX для проверки стартовой руки и конкретного combo timing, но не заменяет полный матч-симулятор. |
| [HearthstoneCurveSimulator](https://github.com/PJensen/HearthstoneCurveSimulator) | Draw / mana-curve probability model | Расчёт вероятностей добора и кривой | Не полноценный матч-симулятор; актуальность и card coverage требуют отдельной проверки | **Низкая / вспомогательная.** Может дополнять HDMS расчётами добора. |
| [HSMatchSolver](https://github.com/jmikk/hearthstone-matchsolver) | Tournament lineup / ban optimizer | Поиск лучшей Conquest lineup / ban strategy по готовой таблице winrates | Оптимизирует уже заданные matchup rates; сам по себе не исполняет механику матчей и не симулирует замены отдельных карт | **Низкая для core HDMS.** Узкая tournament optimization utility. |
| [HSReplay](https://hsreplay.net/) / [Hearthstone Deck Tracker](https://hsreplay.net/downloads/) / Firestone | Tracker, replay and real-game analytics | Собирают реальные матчи, статистику, winrates, replay, коллекцию и deck data | Не моделируют произвольную гипотетическую колоду через полноценный rules engine; статистика основана на реально сыгранных / загруженных матчах | **Средняя, но другой тип данных.** Конкурируют за мета-аналитику и attention, не за ту же engine simulation. |

## Исторический продуктовый precedent: Spellsource-Server

[Boso101/Spellsource-Server](https://github.com/Boso101/Spellsource-Server) — не просто старый форк-движок. Его README описывает networked adaptation of MetaStone с:
- отдельным launcher и игровым клиентом для Windows / macOS;
- коллекцией карт, collection management and matchmaking;
- Quick Play против AI и игрой онлайн против случайных соперников;
- hosted multiplayer server;
- отдельным command-line match simulator;
- инструкциями к написанию карт, тестам и расширению механик.

В том же README автор заявлял **100% of Hearthstone cards (with a handful of bugs)** плюс сотни community cards. Там же описан автоматический test, который сверял catalogue проекта с актуальным на момент запуска HearthstoneJSON cards.json и находил missing cards. Это важное историческое заявление автора и свидетельство того, что более широкий продукт действительно был реализован как пользовательский клиент + коллекция + сервер + AI + simulator, а не только как библиотека.

Ограничения:
- основная ветка master: последний commit 31.03.2018; репозиторий создан 30.03.2018 и последний раз push metadata фиксирует март 2019;
- само заявление 100% не является независимым differential benchmark; README само признаёт несколько багов;
- старый Launcher / hosted backend не подтверждены как работающие сейчас;
- не смешивать этот legacy product snapshot с активной веткой hiddenswitch/Spellsource, которая сегодня развивается как community-authored card game с отдельной текущей архитектурой.

Это, пожалуй, самый прямой исторический precedent идеи «полный Hearthstone simulator + user-facing collection/deck experience + Quick Play vs AI + hosted online play». Он показывает, что сама продуктовая идея не новая, но не закрывает вопрос о современном поддерживаемом инструменте для проверки актуальных Standard deck hypotheses.
### Что особенно важно в Spellsource

Это не просто старый форк MetaStone:
- История `hiddenswitch/Spellsource` обновлялась 20.12.2026; в репозитории есть отдельные модули game engine, server, web, Python bridge and heuristic trainer.
- `spellsource simulate` принимает sequence deck codes / deck files, AI behaviours, число игр, опцию mirror matchups и aggregation. В документации Python API указано, что возвращаются winrate и другие match statistics; для GameStateValueBehaviour отдельная партия может занимать до минуты на некоторых матчах.
- `GameContext.simulate` поддерживает parallel simulation across matchup pairs; параметр `includeMirrors` включает обратное расположение сторон.
- Heuristic trainer распределяет кандидатов по набору deck matchups и AI opponents, играет обе стороны с общими seed (Common Random Numbers), позволяя сравнивать кандидатов при контролируемой случайностью. Это сильный технический образец A/B evaluation.
- Но проект позиционируется как community-authored Spellsource card game, а не как современный official Hearthstone simulator. `README.md` указывает 230 официальных collectible cards без реализации и ссылается на `docs/missing-cards.md`; на проверенной `develop` ветке этот путь не найден. Фактический набор карточных правил частично скрыт в private submodules; нельзя независимо заявить 100% coverage.
- README описывает сложный локальный stack: Java server, Postgres/Redis, website, image generation/ComfyUI and Unity/Three.js client. Он требует заметной developer setup работы; не подтверждён как готовый hosted service для пользователя, который просто хочет проверить 2 колоды.
- В публичном `spellsource-cards-git/README.md` указаны clean-room rules и запреты на нелицензированные/производные copyrighted card texts. В `.gitmodules` есть private card content and client submodules. Не копировать или форкать исходники/контент, пока не проверены лицензии каждого компонента и права.

### Почему MetaStone важен для продуктовой истории

MetaStone не просто движок в коде. Его README определял продукт как desktop GUI tool для:
- оценки ценности карт;
- построения колод;
- тестирования custom cards;
- оценки performance deck compositions;
- игры AI vs AI / deck simulation.

В сообщениях maintainer 2020 года сказано, что сам MetaStone больше не планируется обновлять: поддержка новых expansions и mechanics требовала большого объёма работы. В README того периода автор также признавал, что AI уступает человеческим игрокам и нужны дополнительные тесты. Это значит, что **идея HDMS имеет исторический precedent**, но не доказывает, что современная ниша полностью закрыта работающим продуктом.

### Вывод: что реально может быть конкурентным преимуществом HDMS

После этой проверки нельзя делать заявления:
- «других симуляторов Hearthstone нет»;
- «HDMS — единственный A/B simulator»;
- «никто не умеет тестировать изменения колоды до игры».

Более узкий и пока не опровергнутый тезис:
**HDMS может стать удобной и transparent Deck Experiment Lab для актуальных Standard/Wild decks, если обеспечит проверяемое покрытие современных карт, быстрый baseline/variant workflow, reproducible matchups и понятную диагностику результата.**

Для решения «строить с нуля / использовать existing engine / hybrid» нужна не новая абстрактная дискуссия, а сравнение существующих engines:
1. HSLab — наиболее близкий современный repository-level Deck Lab, но проверить parser, actual card coverage, bugs and optimizer.
2. Spellsource — активный backend / matchup CLI / training infrastructure; проверить legal card coverage, Standard deck inputs and ability to run independently of community game.
3. Fireplace — сильный Python rules engine with declarative effects, but visible card coverage is old.
4. MetaStone — исторический UX/product reference; не использовать как современную базу без полной оценки card pool and update cost.

**Следующий технический experiment:** зафиксировать 3–5 modern Standard deck matchups и небольшой набор card mechanics; проверить HSLab и Spellsource на одном deck pair + reversed-side run + seed control + event log. Отдельно проверить, какую часть набора HDMS уже поддерживает. Не запускать разработку собственного полного engine и не интегрировать чужой код до результата benchmark и license review.

Источники и дата проверки:
- [MetaStone repository](https://github.com/demilich1/metastone) / [maintainer issue stating no further development](https://github.com/demilich1/metastone/issues/381).
- [Spellsource repository](https://github.com/hiddenswitch/Spellsource), files `spellsource-python/src/spellsource/cmd.py`, `spellsource-python/src/spellsource/utils.py`, `spellsource-game/.../GameContext.java`, `spellsource-heuristic-trainer/.../FitnessEvaluator.java`, `CONTRIBUTE.md`, `.gitmodules`.
- [Legacy Spellsource-Server README](https://github.com/Boso101/Spellsource-Server) — product description, 100% card-coverage claim, hosted client, matchmaking, collection and CLI simulator; [repository history](https://github.com/Boso101/Spellsource-Server/commits/master) shows its old snapshot.
- [Fireplace repository](https://github.com/jleclanche/fireplace) and [HearthSim Fireplace overview](https://hearthsim.info/fireplace/).
- [Official HearthSim simulator index](https://hearthsim.info/simulators/) lists Fireplace, SabberStone, Hearthbreaker, HearthShroud, Soot, Brazier and HearthSim, and explicitly marks several legacy projects unmaintained; [SabberStone README](https://github.com/HearthSim/Sabberstone) records its 2019 98% Year-of-the-Dragon scope.
- [Hearthstone Mulligan Simulator](https://github.com/starfi5h/Hearthstone-Mulligan-Sim).
- [HearthstoneCurveSimulator](https://github.com/PJensen/HearthstoneCurveSimulator); [HSMatchSolver](https://github.com/jmikk/hearthstone-matchsolver).

## Готовая база карт Hearthstone: HearthstoneJSON / hsdata (22.12.2026)

### Краткий вывод

**Технически — да, HDMS может использовать готовый карточный каталог как источник метаданных. Но источник нельзя автоматически считать открытым по лицензии или разрешённым для коммерческого распространения.** В этом разделе раздельно рассматриваются техническая пригодность, игровая полнота и права.

### Что есть в источниках

| Источник | Что предоставляет | Практическое применение |
|---|---|---|
| [HearthstoneJSON API](https://hearthstonejson.com/) | JSON по build и locale; latest endpoint перенаправляет на актуальный build; преобразует файлы из HearthSim/hsdata | Основной кандидат для импорта метаданных карточного каталога |
| [cards.collectible.json](https://api.hearthstonejson.com/v1/latest/enUS/cards.collectible.json) | Только коллекционные карты и базовые герои | Правильная база для deck builder и проверок легальных deck codes |
| [cards.json](https://api.hearthstonejson.com/v1/latest/enUS/cards.json) | Все сущности, представленные как card objects: в том числе неколлекционные карты, герои, hero powers и enchantments | Дополнительный набор для summon tokens, effects и внутренних сущностей симуляции |
| [HearthSim/hsdata](https://github.com/HearthSim/hsdata) | Извлечённые из клиента CardXML/DBF данные; сам репозиторий указывает, что JSON-формат следует брать из HearthstoneJSON | Более низкоуровневый reference / upstream для исследования полей и изменений |

HearthstoneJSON описывает JSON-объекты с идентификаторами (card ID, dbfId), именами, текстом, классом, коллекционностью, cost, attack, health, set, rarity, type и другими атрибутами. Endpoint /v1/latest/ обновляется на новый build, а файлы разделены по локалям. Endpoint `/v1/latest/` перенаправляет на конкретный номер build, а директория каждой локали содержит `cards.collectible.json` и `cards.json`. Номер build нельзя зашивать как постоянный: перед импортом зафиксировать фактически разрешившийся endpoint, locale, дату и checksum. README `HearthSim/hsdata` подтверждает, что исходный репозиторий содержит извлечённые DBF/CardXML-файлы, а для JSON-формата направляет в HearthstoneJSON; его внутренний version marker не следует считать тем же идентификатором, что API build.

### Что это решает, а что — нет

**Решает / сильно сокращает работу:**
- начальное наполнение каталога карт и стабильных идентификаторов;
- названия, cost, stats, class, set, rarity, type, collectible flags и доступные mechanics/tags;
- локализацию в пределах доступных файлов;
- синхронизацию новых/изменённых карточных записей по версии build;
- базовую проверку deck code / состава коллекционной колоды.

**Не решает:**
- исполняемую семантику Battlecry, Deathrattle, triggers, auras, discover, choose-one, targeting, random outcomes, sequencing и interactions;
- полноту и корректность правил карт в симуляторе;
- корректное состояние Standard/Wild, временные bans/rotations и форматы deck validation без отдельной логики;
- AI, матчапы, воспроизводимость и статистическую надёжность симуляций;
- legal right на дальнейшее хранение, упаковку или распространение всех полей данных.

Текст карточки и tags — это полезные inputs для анализа и разметки, но не исполняемый rules engine. Нельзя считать, что импорт 7,800+ records автоматически означает поддержку 7,800+ эффектов. Для каждой карты нужен отдельный статус: реализовано и протестировано / известная частичная реализация / unsupported / не проверено; статус должен опираться на тесты механик и interactions.

### Права и ограничения

HearthstoneJSON указывает, что **сам сайт HearthstoneJSON.com лицензирован CC0, но JSON-файлы содержат данные, защищённые авторским правом Blizzard Entertainment**. Поэтому CC0 сайта не следует трактовать как CC0 на названия, тексты, атрибуты или полный массив карточных данных. Сам проект заявляет, что не аффилирован с Blizzard. Для изображений у HearthstoneJSON есть отдельная документация Image API: она говорит, что API можно использовать без ограничений, просит не встраивать напрямую на высоконагруженные сайты и отдельно приглашает связаться с HearthSim для коммерческого использования. Это полезное разрешение на использование самого API как сервиса, но страница не снимает однозначно вопрос прав на underlying Blizzard artwork; для платного продукта требуется письменное подтверждение от HearthSim и проверка прав на сами изображения.

Отдельно, Blizzard Developer API Terms of Use (официальная версия, last updated 01.10.2019) требует зарегистрировать приложение и API key. Условия содержат существенные ограничения: Developer API/Data нельзя использовать для маркетинга или монетизации, Data нельзя продавать/лицензировать третьим лицам, права Blizzard остаются за Blizzard, а данные, полученные через API, имеют требования по обновлению и retention (в частности, указано max 30-day TTL). Эти положения относятся к официальному Blizzard Developer API и не являются лицензией HearthstoneJSON; однако они показывают, что официальный API нельзя автоматически принимать за источник для коммерческой модели HDMS.

**Вывод по правам:** для закрытого локального ingestion-прототипа HearthstoneJSON — сильный технический кандидат; сохранять provenance и версию и не делать вывод, что такой импорт уже очищен для коммерческого распространения. Перед публичным/монетизируемым HDMS получить актуальное юридическое заключение о конкретных полях JSON, кэшировании, распространении и отображении. Для card art дополнительно запросить у HearthSim письменное подтверждение коммерческих условий Image API и проверить underlying artwork rights. Не считать CC0 сайта универсальной лицензией на JSON или изображения.

### Рекомендованный технический путь для HDMS

1. **Не писать карточный каталог вручную.** Сделать отдельный ingestion spike, который читает HearthstoneJSON в нормализованную внутреннюю схему HDMS.
2. Начинать с cards.collectible.json для колод и deck builder. Подключать полный cards.json только для тех неколлекционных сущностей, которые нужны движку.
3. Сохранять источник, locale, build/version, дату импорта и checksum входного файла. Для воспроизводимых симуляций каждая сессия должна ссылаться на конкретную версию card catalog; не использовать незаписанный moving latest.
4. Разделить Card Catalog и Card Rules: карточная запись хранит данные, а исполняемое поведение подключается отдельно через engine handler / script / DSL. Каждая карта без подтверждённого обработчика получает явный unsupported status, а не эвристическую фиктивную реализацию.
5. Построить diff между build snapshots: новые, изменённые и удалённые карты формируют очередь coverage review и regression tests.
6. До public/commercial release закрыть legal gate: определить, что именно разрешено использовать/хранить/отображать, и при необходимости заменить источник на лицензированный или собственный разрешённый dataset.

### Решение для продуктовой стратегии

HearthstoneJSON может убрать значительную часть ручной работы по **каталогу**, поэтому гипотеза «нужно сначала вручную создать всю базу карт» неверна. Но основная трудоёмкость HDMS остаётся в достоверной реализации и проверке механик, взаимодействий, AI и matchup simulation. Следующий рациональный шаг — небольшой ingestion + coverage proof, а не немедленная разработка полного engine и не копирование кода/данных конкурента.

Источники для актуализации:
- [HearthstoneJSON API and data notes](https://hearthstonejson.com/) — API structure, latest redirect, upstream and copyright note.
- [HearthstoneJSON card schema](https://hearthstonejson.com/docs/cards.html) — cards.json / cards.collectible.json and field documentation.
- [HearthSim/hsdata](https://github.com/HearthSim/hsdata) — current extracted client data and version marker.
- [Blizzard Developer API Terms of Use](https://www.blizzard.com/en-us/legal/a2989b50-5f16-43b1-abec-2ae17cc09dd6/blizzard-developer-api-terms-of-use) — registration, usage limits, data licence, monetization and retention restrictions.
- [Spellsource README](https://github.com/hiddenswitch/Spellsource) — independent example of using HearthstoneJSON's collectible-card feed.
