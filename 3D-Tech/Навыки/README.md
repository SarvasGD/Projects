# Навыки ViK

Локальные навыки определяют критические когнитивные переходы технологии. Они дополняют внешние навыки, но не заменяют общий Стандарт.

| Навык | Когда вызывать | Основной результат |
|---|---|---|
| [Asset Specification Engineer](asset-specification-engineer/SKILL.md) | Новый/неоднозначный ассет, сырой запрос, mixed style/identity refs, сложный объект | Intent Brief, Evidence Pack, Design Brief, Technical Asset Specification |
| [Geometry Parameterizer](geometry-parameterizer/SKILL.md) | После Design Lock и технического описания 2D/2.5D/3D или движения | Параметрическая спецификация с единицами, источниками и допусками |
| [Asset Specification Reviewer](asset-specification-reviewer/SKILL.md) | Перед передачей ТЗ Рукам и после существенных изменений спецификации | Gap/contradiction report и проверка трассируемости |

## Внешние вспомогательные библиотеки

| Проект | Роль | Граница |
|---|---|---|
| [GitHub Spec Kit](https://github.com/github/spec-kit) | MIT; шаблоны specification, clarification, checklist, analysis и tasks | Framework, не библиотека визуальных ассетов; адаптировать выборочно |
| [Integralist Agent Skills: clarify](https://github.com/Integralist/agent-skills/tree/main/.agents/skills/clarify) | MIT; контекст сначала, вопросы только о неизвестном | Не спрашивать факты, которые можно проверить самим |
| [Integralist Agent Skills: research](https://github.com/Integralist/agent-skills/tree/main/.agents/skills/research) | MIT; evidence-based research и source documentation | Адаптировать к доступным браузерным/поисковым инструментам среды |
| [Superpowers brainstorming](https://github.com/obra/superpowers/tree/main/skills/brainstorming) | MIT; выявление скрытых продуктовых решений | Не требовать согласования каждой технической детали |
| [CadQuery](https://github.com/CadQuery/cadquery) | Apache-2.0; параметрические CAD-примеры | Методический ориентир для именованных размеров/операций, не готовый Three.js runtime |
| [threejs-object-sculptor](https://github.com/linegel/threejs-complete-set-of-skill/tree/main/skills/threejs-object-sculptor) | ISC; многовидовой разбор, landmarks, выбор представления, единая геометрия и отдельные камеры | PILOT-кандидат для сложных предметов; не заменяет ViK Evidence Pack и параметризацию |
| [threejs-procedural-geometry](https://github.com/scottstts/Threejs-Awesome-Graphics-Agent-Skills/tree/main/skills/threejs-procedural-geometry) | MIT; polygon-first операции, loft/revolve/sweep/solidify/bevel, topology и assembly audits; в составе есть запускаемый selftest | MODULES ONLY / PILOT; проверять совместимость и selftest в целевом проекте до копирования |
| [img2threejs](https://github.com/img2threejs/img2threejs) | Apache-2.0; многоэтапная генерация процедурной геометрии и строгие pass gates | Кандидат для standalone/single-image процедурного маршрута; не считать все его интегрированные workflow-модули доступными или применять как основной multi-view pipeline без адаптации |
| [vibe-model](https://github.com/vibe-stack/vibe3d/tree/main/.agents/skills/vibe-model) | MIT; детерминированный preview-first цикл для hard-surface | Взять цикл «самое существенное исправление → новый preview»; не перенимать фиксированные score/лимит итераций как критерий приёмки |

## Правило выбора

- Asset Specification Engineer вызывается для новых/неоднозначных ассетов или сырой художественной хотелки.
- Clarify запускается только при открытом вопросе, который нельзя разрешить из контекста/источников.
- Research запускается при нехватке evidence или необходимости проверить внешний факт.
- Geometry Parameterizer вызывается после Design Lock и Technical Asset Spec.
- Asset Specification Reviewer проверяет передачу между Мозгом и Руками.
- Code-generation и QA skills выбираются после parameterization; один навык не заменяет весь pipeline.
- Для сложной реконструкции по нескольким фото сначала пробовать threejs-object-sculptor как методическую опору, затем выбирать/пилотировать геометрические модули для нужных поверхностей и проверок.
- Навыки не заменяют поиск code-native assets: сначала проверяется возможность REUSE/ADAPT/MODULES ONLY, после — подбирается способ исполнения.
