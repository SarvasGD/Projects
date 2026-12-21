# Video RK - M&S

Каноническая папка отдельного AI-video production project Rival Knight: Might and Shield.

## Структура

- 00_briefs/ — approved Intent Brief, Design Brief и Design Lock.
- Refs/ — единственное место для принятых video references; категории — в Refs/README.md.
- 02_keyframes/ — принятые keyframes отдельных shot.
- 03_clips/ — принятые AI-generated clips и их lineage.
- 04_edits/ — монтажные проекты, overlays и audio-edit sources.
- 05_exports/ — только утверждённые финальные экспорты.
- 06_logs/ — generation log, prompts, model/version/settings, source lineage, licence и QA.

## Обязательные правила

1. Не сохранять generic image-search slop или случайные AI-картинки как проектные refs. Сначала проверить точное соответствие GDD, визуальной идентичности и назначению.
2. Любой принятый ref, keyframe, clip или экспорт сохранять как реальный бинарный файл в соответствующей папке Git. Ссылка/preview/чат не являются сохранённым asset.
3. Для каждого принятого бинарного файла фиксировать происхождение, автора/source/run ID, дату, модель и версию, prompt/настройки, входные refs, lineage, лицензию/условия и QA-решение.
4. Отклонённые попытки не засоряют репозиторий. Полезные выводы фиксируются кратко в production log.
5. Не загружать уникальный IP в облачный генератор до проверки input terms, output rights, commercial use и обработки загруженных материалов.
6. Сценарий и утверждённые gameplay facts определяются GDD/TDD и ТЗ ролика; эта папка хранит production assets и их происхождение, а не дублирует дизайн.

На момент создания структуры принятых бинарных references, keyframes и video clips ещё нет. Папки заполняются после фактического принятия материалов.
