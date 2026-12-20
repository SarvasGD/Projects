# ТЗ: исследование и стандарт AI-видеопроизводства

**Область:** альтернативная технология / FUTURE / RESEARCH ONLY.  
**Не часть:** основного code-native стандарта ViK («Всё из кода»).  
**Заказчик:** владелец портфеля.  
**Ответственный мозг:** назначенный чат-видеопродюсер на базе ChatGPT.  
**Руки:** доступные AI image/video-модели, веб-сервисы, локальные inference tools и специализированные агенты.  
**Первый прикладной проект:** Rival Knight: Might and Shield.  
**Статус:** исследование и проектирование стандарта ещё не завершены.

## 1. Цель

Разработать компактный, практически проверяемый **стандарт производства видео с помощью генеративных AI-моделей** — от идеи и референсов до последовательных shots, монтажа, QA и сохранения исходников.

Стандарт должен:
- позволять создавать game trailers, fake gameplay, cinematic gameplay sequences, combat previews и другие видео для игр без построения самой игры;
- обеспечивать максимально возможный контроль персонажей, дизайна, поз, движения, контакта объектов, камеры, длительности и монтажной непрерывности;
- сокращать число генераций, отбрасываемых из-за непонимания модели, потери идентичности или ошибки физики;
- выбирать технику по задаче: Text-to-Video, Image-to-Video, reference/Omni, first/last/multi-keyframes, motion reference / motion control, video-to-video, targeted video editing и комбинации, реально поддерживаемые конкретным сервисом;
- учитывать бесплатную доступность из РФ, экспортные ограничения, лицензии входных материалов и права на результат;
- использовать Git как внешнюю память: все принятые keyframes, clips, prompts, briefs, settings и QA evidence должны быть сохранены в назначенных папках.

**Принцип:** не существует универсального «правильного prompt». Сначала определяются нужный контроль и ограничения выбранного генератора; затем подбирается способ подачи изображений, keyframes и motion input. Стандарт должен описывать проверяемые переходы между стадиями, а не превращаться в каталог модных моделей.

## 2. Граница с «Всё из кода»

- Основной стандарт ViK и эта задача — разные технологии.
- Не включать Blender, Geometry Nodes, Three.js, Godot, Unity, CAD/DCC-сборку и экспорт готовой сцены как fallback AI-video pipeline.
- Если AI-видеогенерация не справилась с shot, сначала исследовать другие генеративные методы / модели, motion guidance, reference strategy, keyframe design, video-to-video, разбиение на shots или иной генеративный сервис.
- Ручная 3D-анимация, DCC и запись игрового движка — отдельные производственные направления, требующие другого поручения владельца; не подменять ими цель этого исследования.
- Не переносить эту технологию в основной ViK и не менять его канонический стандарт.
- Эта задача находится в папке «Альтернативные технологии» именно по решению о разделении scope.

## 3. Методологическая основа

Использовать проверенную структуру 3D-Tech Methodology, адаптировав её под временные медиа:

| Этап | Аналогия с 3D-Tech | Видео-результат |
|---|---|---|
| 1. Intent Brief | Запрос → Intent Brief | Цель ролика, аудитория, platform, длительность, формат, действие, качество и ограничения |
| 2. Evidence Pack | Evidence Pack | Источники gameplay, character/visual/motion/UI refs, права и недостающие доказательства |
| 3. Design Brief / Lock | Design Brief / Lock | Идентичность персонажей, wardrobe, props, локация, палитра, свет, камера, допустимая вариативность |
| 4. Shot Specification | Техническая спецификация ассета | Shot duration, aspect ratio, fps, camera, start/intermediate/end state, motion, contact, continuity and exclusions |
| 5. Generation plan | Выбор способа реализации | Model/mode, input assets, prompt structure, keyframe map, motion guide, settings, generation constraints |
| 6. Generation and selection | Реализация | Создание отдельных shots, версионность, варианты, selection and rejection rationale |
| 7. Assembly / finishing | Интеграция | Монтаж, compositing, HUD/text overlays, audio, timing, colour and export |
| 8. QA / iteration | Проверка ассета | Identity / motion / contact / continuity / UI / sound / legal checks; focused revisions |
| 9. External memory | Git memory | Сохранение принятых файлов, prompts, refs, settings, model versions, rights and QA evidence |

## 4. Обязательные направления исследования

### 4.1 Методы генерации видео

Исследовать и сравнить:
- Text-to-Video;
- Image-to-Video;
- first-frame / last-frame conditioning;
- multi-keyframe / timeline-based scene control;
- reference images / subject elements / Omni Reference;
- character consistency across multiple shots;
- motion reference / motion control / guided movement;
- video-to-video, targeted editing and extension;
- shot splitting and edit-based continuity;
- hybrid use of image generation and video generation.

Для каждой модели фиксировать реальные compatibility rules: какие способы ввода могут/не могут использоваться одновременно, сколько reference assets допустимо, как ограничивается длительность, ratio, FPS и resolution. Не переносить свойства одной модели на весь класс.

### 4.2 Стабильность визуальной идентичности

Определить:
- какие reference images нужны для персонажа, костюма, оружия, props и локации;
- когда достаточно одного anchor image, когда нужен multi-view / character sheet;
- как фиксировать silhouette, body proportions, armour parts, materials, colours, accessories and left/right identity;
- как переносить identity между shots;
- как обнаруживать и устранять mutation / drift;
- как отделять identity references от style, lighting, camera, motion and UI evidence.

### 4.3 Управление движением и физическим взаимодействием

Отдельно исследовать:
- сложные быстрые действия;
- два персонажа, взаимодействующих друг с другом;
- оружие / щит / armour contact;
- столкновения и реакции;
- движение рук, кистей и хват оружия;
- readable anticipation, contact moment and recovery;
- slow motion, hit-stop, camera movement;
- motion reference libraries, video guides and motion-control functions.

Не путать длительность video clip с длительностью события внутри него. Для удара должны быть отдельно определены wind-up, instantaneous contact, brief impact pause and recovery. Стандарт должен уметь описать тайминг события в пределах более длинного контейнера клипа.

### 4.4 Reference / keyframe strategy

Стандарт должен описать минимальный эффективный reference pack:
- identity / character references;
- style / quality references;
- environment references;
- prop / weapon / object references;
- UI / functional references;
- motion / pose references;
- start / turning-point / end keyframes.

Для каждого источника указывать, что именно он доказывает. Не называть случайную картинку визуальным ориентиром только потому, что она тематически похожа. Не использовать image-search slop как подтверждённую reference base.

### 4.5 Shot design and editing

Определить, как:
- разбивать длинный ролик на shots по смысловым действиям и управляемым генеративным единицам;
- задавать lens / framing / camera movement / screen direction / staging;
- создавать непрерывность между shot A и shot B;
- выбирать точки монтажа, скрывающие допустимый drift, но не скрывающие саму игровую механику;
- добавлять HUD, labels, score, timer, numbers, UI indicators and subtitles отдельным compositing layer, когда генерация текста недостаточно надёжна;
- работать со звуком, sync, impact accents, short holds and slow motion.

### 4.6 Инструменты и доступность из России

Собрать актуальную матрицу не менее чем по 3–5 реальным кандидатам, например Kling, Seedance, Runway, Wan, Veo и Qwen — но финальный список зависит от фактической актуальности.

Для каждого:
- дата проверки;
- доступность из РФ / требование VPN / доступность регистрации;
- доступность в аккаунте владельца или подтверждённый способ проверки;
- бесплатный лимит и точные ограничения;
- какие генеративные режимы доступны в бесплатном уровне;
- watermark / export / resolution / minimum duration;
- commercial use and output rights;
- content upload rights and provider licence;
- локальный hardware requirement, если модель запускается локально;
- стоимость следующих шагов, если бесплатного лимита недостаточно.

**Бесплатность, доступ из РФ, право на загрузку собственного IP и право коммерческого использования — четыре отдельные проверки.** Не считать любой из них следствием другого.

### 4.6.1 Проверенный snapshot возможностей моделей — 21 декабря 2026

Это snapshot опубликованных vendor docs, а не утверждение о доступности сервиса в РФ или в аккаунте владельца.

| Модель | Подтверждённые возможности по документации | Практическое значение для исследования | Не подтверждено |
|---|---|---|---|
| Kling 4.0 | Официальный guide lists T2V / I2V, 3–30s, 720p / 1080p / 4K, 9:16, up to 10 keyframe inputs. Omni Reference: up to 10 images, up to 5 videos, up to 7 elements; combined cap 15 assets. Standalone Keyframes entry does not accept additional reference assets; API docs also describe keyframe-based generation through the Omni entry. | Strong candidate for controlled shot production: keep identity anchors in Omni mode; use Keyframes entry where timeline states matter, or verify exact Omni + keyframe path in selected workspace/API. | Access from Russia, free credits, model version available in account, watermarks and commercial/input rights. Vendor documentation is internally route-specific; test the actual UI/API route. |
| Seedance 2.0 | ByteDance Seed official launch (12 Feb 2026) describes mixed text/image/audio/video input; up to 9 images, 3 video clips and 3 audio clips plus text; up to 15s multi-shot output; promoted for complex multi-subject interactions, motion consistency and physical accuracy. | Especially relevant research candidate for a two-knight sequence because it can consume motion / camera / storyboard references as well as subject images. Prefer a small multi-subject action pilot over a generic beauty shot. | Vendor's qualitative claims are not independent validation. Access from Russia, owner-account availability, free quota, export limits, terms and rights remain to be verified. |
| Wan2.2 TI2V-5B | Official model card lists text+image-to-video, 720p at 24fps. | Candidate for local experimentation without uploading project-specific assets to a hosted generator, subject to owner hardware and setup. | Actual GPU/VRAM, runtime speed, disk space, ease of installation and output quality on owner's machine; 24GB VRAM guidance is an estimate, not a guarantee. |

Sources:
- [Kling 4.0 User Guide](https://kling.ai/quickstart/kling-4-model-user-guide) and [Kling 4.0 API User Manual](https://kling.ai/document-api/api/usage-guide/kling-4-0).
- [Seedance 2.0 official launch](https://seed.bytedance.com/en/blog/official-launch-of-seedance-2-0).
- [Wan2.2 TI2V-5B model card](https://huggingface.co/Wan-AI/Wan2.2-TI2V-5B).

**Selection rule:** do not decide “the best model” from a vendor demo. Select the top two accessible routes only after checking owner account, mode and terms, then compare them on the same approved shot brief and reference package. Judge action readability, subject identity, inter-character contact, camera continuity, artefacts, time/credit cost and rights.

### 4.7 Storage, provenance and versioning

Задать единый формат:
- folder layout;
- asset ID and shot ID;
- file naming;
- model/version and generation mode;
- prompt and settings;
- reference input manifest;
- seed / run ID / date;
- parent asset / edit lineage;
- credits spent / free quota used;
- rights / terms snapshot or link;
- rejection / selection reason;
- QA record.

Принятые изображения и клипы должны сохраняться в Git как бинарные файлы в соответствующих каталогах проекта. Промпт или ссылка без самого файла не заменяет asset. Отвергнутые варианты не обязательно коммитить; их можно кратко регистрировать в журнале.

## 5. Research output — deliverables

1. **Technology Matrix** — актуальная сравнимость AI-video моделей и режимов, ограничения и доступность из РФ.
2. **Method Map** — таблица выбора метода по задаче: identity, motion, complex contact, scene transition, text/UI, editing.
3. **AI Video Production Standard** — компактный рабочий стандарт с этапами, input/output contracts, QA gates, rights and storage.
4. **Prompt / Shot Specification Template** — шаблоны, которые заставляют задавать действие, камеру, тайминг, reference role and continuity.
5. **Production Asset Register Template** — реестр references, keyframes, clips, generations and rights.
6. **Practical validation** — один ограниченный прикладной test shot на Rival Knight, выбранный после чтения его GDD/TDD/deconstruction. Результат должен подтвердить или опровергнуть конкретные пункты стандарта.

Стандарт не считается валидированным только потому, что в нём описаны функции моделей. Нужен фактический pilot output и documented QA.

## 6. Work breakdown, сроки и критерии

| Пакет | Содержание | Deliverable | Оценка |
|---|---|---|---:|
| AV-0 | Сверить scope, прочитать 3D-Tech methodology и Rival Knight reference docs; зафиксировать терминологию AI-video | Intent Brief + research outline | 1–2 ч |
| AV-1 | Исследовать текущие методы и 3–5 генераторов; проверить актуальные режимы, ограничения, terms and Russia access | Technology Matrix + source pack | 4–8 ч |
| AV-2 | Синтезировать pipeline: reference strategy, Design Lock, shot spec, motion, editing, continuity, QA, rights, Git storage | Draft AI Video Production Standard | 4–7 ч |
| AV-3 | Применить draft к одному контролируемому shot Rival Knight; записать actual result, prompts, cost/time and defects | Pilot validation report + revised standard | 3–6 ч |
| AV-4 | Сверить против 3D-Tech principles, сократить, устранить conflicts and publish routes | Final standard + README route | 1–2 ч |

Оценка первого полного результата: **13–25 часов активной работы**, ориентир 4–7 рабочих дней при 4 ч/день. Срок зависит от реальной доступности сервисов и времени генераций. Это исследование + ограниченная валидация, не производство полного trailer.

## 7. Критерии готовности

- Методы видео генерации определены и не смешаны.
- У каждой рекомендации есть актуальный источник и дата проверки.
- Ограничения режимов одного сервиса не приписаны другим.
- Для каждого важного workflow есть понятные входы, выходы, decision gates and failure paths.
- Нет подмены AI-video задач Blender / engine / DCC.
- Генеративный reference pack разграничивает identity / style / UI / motion.
- Видеоклип и событие внутри него имеют отдельные временные параметры.
- Free, Russia access, input rights and commercial rights разделены.
- Все принятые pilot assets и provenance saved in Git.
- Практический Rival Knight shot проверяет хотя бы один critical use case.
- Стандарт компактный, пригоден к повторному использованию и не дублирует ViK.

## 8. Ограничения

- Не менять основной [Стандарт ViK](../Docs/Стандарт%20разработки%20по%20технологии%20-%20Всё%20из%20кода.md), его навыки или существующие code-native задачи.
- Не редактировать замороженное ТЗ зеркального ролика Rival Knight.
- Не генерировать и не утверждать внешние материалы как references без проверки релевантности и прав.
- Не загружать уникальный IP владельца в сервис с неприемлемыми Input / Output terms.
- Не использовать платные сервисы / кредиты без явного согласования расходов.
- Не строить стандарт только по маркетинговым заявлениям поставщиков: нужен практический test.
