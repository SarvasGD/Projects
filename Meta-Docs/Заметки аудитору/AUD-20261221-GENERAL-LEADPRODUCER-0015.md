# AUD-20261221 — Durable memory / AI-output reconciliation gap

**Тип:** системное замечание на аудит AI_WORKFLOW, ролей и механизма внешней памяти.  
**Источник:** повторяющийся сбой в работе ведущего продюсера портфеля; выявлен и частично исправлен в задаче 21.12.2026.  
**Затронутые области:** Lead Producer, проектные чаты, AI-generated media, исследование конкурентов, маркетинг / продуктовые выводы, Git external memory.

## 1. Наблюдаемые симптомы

В одной задаче по Rival Knight / HDMS проявились несколько вариантов одной системной проблемы:

1. ChatGPT нашёл материалы и сделал выводы, но часть результатов не была корректно перенесена в канонические проектные документы.
2. Обнаруженный конкурент Hearthstone Lab сначала упоминался только в межпроектном продюсерском резюме; в HDMS Vision и competitor analysis оставались устаревшие claims об уникальности matchup simulation.
3. Сгенерированные через image-search generic medieval knight images были показаны как "ориентиры", хотя не соответствовали игре и не были обоснованными проектными references. Пользователь справедливо классифицировал их как нейрослоп.
4. Конкретные gameplay facts GDD были сведены к поверхностным формулировкам: цветовые коды описаны как самостоятельные UI-элементы, а мгновенный контакт ошибочно превращён в 5–10-секундное действие.
5. Был предложен Blender / Three.js fallback, хотя поручение было именно про AI-generated video from text/images. Это означало потерю границ задачи и смешение независимых технологий.
6. Внешняя память не содержала полного соответствия «полезный результат чата → canonical file / binary asset / route». Поэтому часть знаний могла исчезнуть после сброса контекста.

Это не просто стилистические ошибки ответа. Все пункты связаны с отсутствием надёжного цикла write-through + closure verification.

## 2. Предполагаемая первопричина

Предварительная гипотеза — **модель оптимизирует завершение текущего ответа, но не всегда выполняет отдельную операцию durable-output reconciliation**.

Конкретные системные причины:
- В начале задачи не строится даже внутренняя карта «новый факт/решение/артефакт → каноническое место хранения».
- PROJECT_REGISTRY иногда становится удобным catch-all местом вместо проектного Vision / competitor analysis / marketing source.
- Поиск внешнего источника или генерация картинки ошибочно воспринимается как достаточный deliverable, хотя его relevance, source quality, rights, provenance и место хранения не проверены.
- После нескольких параллельных шагов модель может перейти к финальному ответу до сверки изменённых файлов, ссылок, старых claims и актуального Git HEAD.
- Качество финального ответа ошибочно принимается за завершённость работы; наличие полезной информации только в чате не воспринимается как незакрытый долг памяти.

**Важно:** это гипотеза о процессе, а не утверждение о внутреннем механизме модели. Нужен аудит регламентов и практическая проверка предложенных gates.

## 3. Исправление, уже применённое локально

В Meta-Docs/roles/lead_producer.md добавлены правила:

- **Durable Output Map:** внутренняя карта новых фактов, owner decisions, рекомендаций, гипотез, deliverables и assets с привязкой к canonical Git locations.
- **Canonical write-through:** детальные уникальные продуктовые, конкурентные, маркетинговые и монетизационные выводы сохраняются в соответствующих project docs; PROJECT_REGISTRY остаётся кратким summary / router.
- **Durable Memory Closure Gate:** перед финалом каждый новый полезный результат должен быть сопоставлен с Git-источником; обновлённый файл перечитан, ссылки и HEAD проверены; несохранённый результат явно обозначается.
- **Binary media in Git:** принятые изображения, keyframes, клипы, mockups и другие бинарные deliverables сохраняются реальными файлами в правильной папке проекта вместе с provenance; внешняя ссылка или описание не заменяют asset; случайный image-search слоп не считается reference.

Это пока локальное применение в роли ведущего продюсера, не изменение общего AI_WORKFLOW.md и не утверждение, что проблема решена для всех ролей.

### Практическое доказательство применения на задаче 21.12.2026

- Rival Knight: переписаны роль видеопродюсера и AI-video ТЗ по каноническому GDD и деконструкции; создано стартовое сообщение для одного видеопродюсерского чата; заведена Video/README.md с требованиями к binary asset storage.
- AI-video research task вынесен в 3D-Tech/Альтернативные технологии отдельно от основной code-native технологии ViK; добавлен в navigation.
- HDMS: Vision очищен от прежнего claim «единственный matchup simulator»; Deck Lab оформлен как часть приложения; source-level анализ HSLab дополнен историческими MetaStone и SabberStone, активным Spellsource CLI/engine, Fireplace, Hearthbreaker, HearthShroud и узкими simulator tools. Все подробности добавлены в HDMS/docs/03_competitor_analysis.md, краткий портфельный summary — в PROJECT_REGISTRY.
- Space Troopers TD: обнаружение и ограничения исходных ссылок сохранены в Meta-Docs/PROJECT_REGISTRY.md; качество и состояние проекта не выдумывались без доступного GDD / Figma / Qwen export.
- Видеопродюсерский pipeline не использует generic image-search slop как reference; будущие принятые изображения обязаны сохраняться в Git как бинарные файлы в правильных каталогах.

## 4. Что прошу аудитора проверить / решить

1. **Общий write-through стандарт.** Достаточно ли описан в AI_WORKFLOW.md обязательный выбор canonical project source, или нужно добавить короткий универсальный "Durable Output Map" этап?
2. **Closure gate.** Нужен ли общий обязательный final gate для любой нетривиальной задачи: novelty reconciliation → canonical update → links/navigation → reread/verify → concise sync summary?
3. **Project Registry boundary.** Следует ли явно запретить использовать PROJECT_REGISTRY.md как единственное хранилище подробных продуктовых / competitor / marketing analyses, оставив в нём только краткое резюме и ссылки?
4. **Media evidence.** Внести ли универсальное правило: никакая image-search result / generated image не становится project reference без relevance review, source / rights classification и сохранения accepted binary in Git?
5. **One-chat / agent roles.** Добавить ли стандартный контракт, по которому ChatGPT Brain сохраняет все полезные результаты и prompts, а Qwen / другие агенты выступают только руками и не становятся отдельной долговременной памятью?
6. **Verification and claims.** Как enforce-ить проверку фактов исходных GDD / deconstructions, durations, UI semantics, model constraints and tool terms до постановки / финального ответа?
7. **Minimality.** Сохранить регламент коротким: не превращать каждый микрошаг в новый документ или тяжёлую отчётность. Нужен минимальный guardrail с высокой вероятностью предотвращения потери внешней памяти.

## 5. Предлагаемое решение на рассмотрение

Предлагаю аудитору проверить возможность включить в общий AI_WORKFLOW.md всего один компактный раздел:

**Before finalizing a non-trivial task:**
1. Identify all new durable facts, decisions, recommendations, links, prompts and binary assets.
2. Match each to the existing canonical project file / asset folder. Prefer existing files; create new only if no correct home exists.
3. Update project-specific sources; update registry only as summary/router.
4. Save accepted binary media in Git with provenance; never present generic/unverified image results as project references.
5. Re-read changed documents, validate routes and check current HEAD.
6. If any durable result remains unsaved, either save it or explicitly state why it could not be saved.

This is a proposal for review, not a self-authorized change to global AI_WORKFLOW.

## 6. Ограничения / безопасность

- Записка не просит аудитора открывать Meta-Docs/BD/; этот путь остаётся полностью запрещённым.
- Не читать чужие incoming auditor notes и не изменять центральную Заметки аудитору.md.
- Не считать локальное изменение Lead Producer role достаточным доказательством исправления всех project roles.
- Не копировать в общий workflow весь локальный Rival Knight production standard; извлечь только повторно применимый guardrail.
- Не приостанавливать проектную работу в ожидании обработки этой записки.


## 7. Дополнение: проверка конкурентного landscape HDMS

После первоначального создания записки исследование HDMS было расширено за пределы Hearthstone Lab: найден официальный HearthSim directory с несколькими engine/simulator implementations, включая SabberStone (AI + GUI/CLI, 98% Year of the Dragon card implementation in 2019), Fireplace, Hearthbreaker, HearthShroud и другие архивные движки; также подтверждён MetaStone как исторический full GUI deck builder / AI simulator и **Spellsource-Server как исторический hosted product precedent**: README 2018 года описывает client/launcher, collection management, Quick Play vs AI, matchmaking, hosted server и CLI simulator, с авторским заявлением 100% official cards (with bugs) и automated HearthstoneJSON catalogue test. Основная ветка Spellsource-Server последний раз коммитилась 31.03.2018; это исторический self-reported snapshot, не современный сервис и не независимая проверка полноты. Нынешний hiddenswitch/Spellsource — отдельная активная engine/server ветка с CLI matchup simulation и AI trainer, но с другим основным продуктом и неполным official-card coverage по README. Все выводы и границы доказательств сохранены в `HDMS/docs/03_competitor_analysis.md` и отражены в `HDMS/docs/01_vision.md` / `Meta-Docs/PROJECT_REGISTRY.md`. Это пример canonical write-through: исследование не осталось в чате и не ограничилось реестром.
