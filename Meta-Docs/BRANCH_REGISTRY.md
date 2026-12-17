# Реестр веток и Pull Request

**Срез:** 18.12.2026. **Репозиторий:** SarvasGD/Projects.  
Реестр — оперативная сводка; перед merge/cleanup всё равно перепроверяй GitHub refs, compare, PR и CI.

## Текущее состояние refs

Фактические refs по GitHub на момент проверки: три ветки. HEAD main на начало этой документационной итерации — e292279f81cf49f0cac2173e260643f21d30b696; текущий main продвинется на commit этой документационной итерации.

| Ветка | HEAD на момент проверки | Назначение | Статус |
|---|---|---|---|
| main | e292279f81cf49f0cac2173e260643f21d30b696 | Основная ветка рабочего пространства | active / canonical |
| organizer-sync-convergence-0.6.1 | 02fc52976f71023d1d99019b6e130431b04dcb24 | Organizer v0.6.1, PR #30 | active / PR open |
| docs/chesskeep-docs-consolidation-2026-12-16 | 702d9b11ea38645c9dd9cad4548bd050e42f4d51 | Консолидация документов ChessKeep, PR #31 | active / PR open |

## Активные Pull Request

| PR | Проект / задача | Live-состояние | Что требуется дальше |
|---|---|---|---|
| [#30](https://github.com/SarvasGD/Projects/pull/30) | Organizer v0.6.1 — крупная функциональная/MVP-веха | Open; branch organizer-sync-convergence-0.6.1; head 02fc529; compare с main: 50 ahead / 17 behind; 11 файлов | Ветка расходится с текущим main. Её diff отражает старую структуру Organizer; перед интеграцией синхронизировать с актуальным main, сохранить новые изменения обеих сторон и повторить CI на конечном HEAD. PR CI #49812541575 успешен на исходном HEAD 02fc529, но не подтверждает синхронизированный commit |
| [#31](https://github.com/SarvasGD/Projects/pull/31) | ChessKeep — консолидация GDD, roadmap и статусов | Open; branch docs/chesskeep-docs-consolidation-2026-12-16; head 702d9b1; compare с main: 1 ahead / 16 behind; 23 файла в Chess+/ChessKeep; GitHub metadata: mergeable=false | Не считать содержимое PR частью main. Перед интеграцией сравнить актуальные документы и сохранность evidence, синхронизировать с main и провести проверки на конечном HEAD. PR CI на точном HEAD не обнаружен |

## Ошибка CI Organizer после переименования каталога

- Push workflow run [#50106057149](https://github.com/SarvasGD/Projects/actions/runs/50106057149) завершился failure на commit 1fb12346c0a509ff20ae4bfd840000ca2f0d6890 от 17.12.2026.
- Упал только шаг Validate Manifest V3; последующие шаги были пропущены.
- Причина: каталог проекта переименован из Google-Search-AI-Chat-Organizer/ в GS-AI-Chat-Organizer/, а workflow продолжал использовать старый working-directory.
- Путь в workflow исправлен в текущей документационной итерации. Результат нового push CI на её commit нужно проверить отдельно; старый failure не является результатом исправленной версии.

## Завершённые ветки Organizer

| Ветка | Последний известный HEAD | Результат |
|---|---|---|
| feature/aimode-classification-prototype-v0.4.0 | 8fb24561edf80069e4efff3eaeb609c837b45fec | Superseded, удалена workflow #49152461098 |
| feature/google-ai-chat-organizer-prototype-gate | 824f6ca6cd4f4a4dc88b517b41f8f73b5351520a | Уникальный ordinary-Google-Search negative case перенесён в PR #19; ветка удалена workflow #49152461098 |
| feature/prototype-v0.4.1-live-dom-audit | d0a83e8e127ca749fa6a468e794d6135775ecc1e | Ahead=0, diff пустой; ветка удалена workflow #49152461098 |
| probe/edit-access-check | 32132639cea5bcaa1fa2af40eafa14b5aa03f661 | Временная probe-ветка, tree совпадал с main; ветка удалена workflow #49152461098 |
| organizer-ui-workflow-0.4.4 | 146a3b50b9e29fef1a55f7a9e0658c126560f1a0 | PR #19 merged; head branch удалена cleanup workflow |

## История PR

| PR | Проект / задача | Статус |
|---|---|---|
| [#19](https://github.com/SarvasGD/Projects/pull/19) | Organizer v0.6.0 reconciliation sync | Merged; merge SHA a15e6ab6f7594f88d4e05db06127d4afe410b11f |
| [#30](https://github.com/SarvasGD/Projects/pull/30) | Organizer v0.6.1 | Open |
| [#31](https://github.com/SarvasGD/Projects/pull/31) | ChessKeep document consolidation | Open |
| [#15](https://github.com/SarvasGD/Projects/pull/15) | Organizer v0.4.0 | Closed without merge; superseded by PR #16 |
| [#16](https://github.com/SarvasGD/Projects/pull/16) | Organizer v0.4.1 | Merged |
| [#17](https://github.com/SarvasGD/Projects/pull/17) | Organizer v0.4.2 | Merged |
| [#18](https://github.com/SarvasGD/Projects/pull/18) | Organizer v0.4.3 | Merged |
| [#24](https://github.com/SarvasGD/Projects/pull/24) | Rival Knight Stage 2 — GDD | Merged |
| [#25](https://github.com/SarvasGD/Projects/pull/25) | Rival Knight Stage 3 — TDD | Merged |
| [#27](https://github.com/SarvasGD/Projects/pull/27) | Rival Knight Stage 4 — ТЗ | Merged |
| [#28](https://github.com/SarvasGD/Projects/pull/28) | Rival Knight — визуальная планка, ревизия 2 ГДД/ТДД/ТЗ | Merged |
| [#29](https://github.com/SarvasGD/Projects/pull/29) | Rival Knight — выдача инкрементов ТЗ-1/ТЗ-6 исполнителю | Merged |

## Правила предотвращения накопления refs

- Для закреплённых исполнителей с write-доступом базовый режим — прямые логические коммиты в main внутри назначенной папки, если нет специального gate или параллельной работы.
- Для крупной изолированной итерации — одна рабочая ветка и один PR; не создавать отдельные ветки для файлов и мелких исправлений.
- После merge head branch автоматически удаляется workflow .github/workflows/cleanup-merged-branches.yml.
- Orphan/superseded refs удаляются только через exact-SHA allowlist .github/branch-cleanup.json с повторной проверкой SHA, защиты и open PR.
- Не считать ветку удалённой, пока она действительно не отсутствует в GitHub refs.
