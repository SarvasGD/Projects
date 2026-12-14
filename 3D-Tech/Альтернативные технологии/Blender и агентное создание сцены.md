# Альтернативная технология: Blender + AI-агент

**Статус: FUTURE / RESEARCH ONLY. Не часть ViK.**

## Назначение

Агент получает задачу, пишет/изменяет Blender Python или Geometry Nodes, запускает Blender, проверяет viewport/render и поставляет результат как Blender scene / mesh / texture / render. Это самостоятельная технология: финальный asset производится в DCC-среде, а не в целевом игровом runtime-коде.

## Исследовательские заготовки

| Ресурс | Что содержит | Предварительная роль / ограничение |
|---|---|---|
| [FI ShipKit](https://github.com/savannah-i-g/fi-shipkit) | Blender/Geometry Nodes ship-generation toolkit | Генерация/вариация кораблей в Blender; проверить актуальную лицензию и зависимости до использования |
| [kzsh/SpaceshipGenerator](https://github.com/kzsh/SpaceshipGenerator) | Blender-based procedural spaceship generator | DCC-generated geometry, не Three.js code asset; проверить license/status |
| [Leonxlnx/unsung-vale](https://github.com/Leonxlnx/unsung-vale) | Процедурная игровая сцена; герой строится Blender Python script, код MIT | Пример game asset production через Blender scripting; audio и сторонние материалы исключены лицензией, см. CREDITS |
| [6wheel/Ortho](https://github.com/6wheel/Ortho) | Ортографические виды из существующей 3D-модели | Custom license: non-commercial use + attribution; только некоммерческое исследование |
| [lubocsu/blueprint-3d-sheet](https://github.com/lubocsu/blueprint-3d-sheet) | Инженерный лист из чертежа/CAD/фото/текстового брифа | Уточнить LICENSE, Claude Code/CLI требования и реальный output pipeline перед применением |
| [shrugg0/blueprint-maker](https://github.com/shrugg0/blueprint-maker) | Skill/CLI для аннотированного blueprint | В репозитории не обнаружена LICENSE; только наводка на исследование, код не копировать |
| [Fatcatcreate/2D-to-3D-Converter](https://github.com/Fatcatcreate/2D-to-3D-Converter) | Visual Hull reconstruction по 6 готовым silhouettes | Не создаёт ортографии; LICENSE не обнаружена |
| [vc-bonn/torchhull](https://github.com/vc-bonn/torchhull) / [unclearness/vacancy](https://github.com/unclearness/vacancy) | Silhouette-based Visual Hull / voxel carving | Исследовательские CAD/mesh conversion tools, не runtime code asset |
| [gumyr/build123d](https://github.com/gumyr/build123d) | Python parametric CAD + technical drawings | CAD output/engineering drawings, отдельная технология |
| [vul-os/kerf](https://github.com/vul-os/kerf) | BREP → 2D hidden-line / orthographic drawings | CAD conversion, не code-native game asset |
| Ortho2CAD | Vision-language conversion from raster drawings to CadQuery code | Проверять точный проект, лицензию и исполняемость; CAD pipeline, не Three.js runtime |

## Возможный агентный цикл

1. Agent preflight: реальная возможность запускать Blender, писать/сохранять scene, делать viewport/render, экспортировать и проверять.
2. Design Brief + reference evidence, отдельный от ViK.
3. Сборка сцены Python/Geometry Nodes.
4. Blender validation: shape, camera, scale, material, object hierarchy, polygon count.
5. Экспорт и проверка целевого формата, лицензии и прав.
6. Если конечный target — игра, отдельно оценить переход из Blender в runtime; экспортированный меш остаётся готовым внешним арт-ассетом.

## Риски / открытые вопросы

- Требуется агентный доступ к GUI или локальному Blender; текстовый чат без выполнения инструментов не исполняет этот pipeline.
- Скрипт может создавать неправильную геометрию и сам себя неверно оценивать; нужны независимые контрольные виды.
- Бесплатный/open-source Blender не делает все плагины, models, textures и exported content автоматически свободными.
- Код скрипта и результат (mesh/texture/material) — разные объекты прав.
- Geometry Nodes graphs и Blender Python-код нужно хранить с версиями Blender и addon dependencies.
