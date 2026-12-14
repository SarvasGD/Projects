# Stage 16 — Cross-platform Export Presets

**Статус:** конфигурация трёх платформенных профилей подготовлена (14.12.2026).
**Движок проекта:** Godot 4.7.2 (по текущему CI проекта).
**Область:** `export_presets.cfg`, `project.godot`, локальные исключения Git и техническая документация.

## Профили экспорта

| Preset | Platform / output | Ключевые параметры |
|---|---|---|
| Windows Desktop | `build/win/ChessKeep.exe` | x86_64; PCK встроен в EXE |
| Web | `build/web/index.html` | threads выключены; адаптивный canvas; GDExtension выключен |
| Android | `build/android/ChessKeep.apk` | ARM64; штатный APK template; INTERNET выключен; пакет `com.sarvasgd.chesskeep` |

Все пути относительны каталогу ChessKeep. Генерируемые `build/`, `.godot/` и `android/build/` исключены из Git.

## Sensor orientation

Android orientation задаётся проектной настройкой `display/window/handheld/orientation=6` (`DisplayServer.SCREEN_SENSOR`). Godot 4.7 не использует для этого отдельный параметр `screen/orientation` в Android preset. Сенсор может выбирать портретную или альбомную ориентацию; предыдущий Stage 14 обеспечивает адаптивную компоновку.

## Границы профилей

- Android preset выпускает APK, что соответствует указанному в roadmap пути `.apk`. Gradle/AAB не включены.
- Release keystore и секреты подписи не добавляются в Git; при необходимости они задаются локально через export credentials / Editor Settings.
- Web без threads не требует COOP/COEP cross-origin isolation headers, но на обычном хостинге должен раздаваться по HTTPS (localhost подходит для разработки); потенциально проигрывает threaded build по производительности и аудио. Это сознательный обмен ради более простой конфигурации хостинга.
- Публикация Steam, Google Play, домены, серверы и платные сервисы не входят в этап.

## Проверка и профилирование

Профили и их опции записаны и сверены с интерфейсом export options Godot 4.7.2. Платформенные бинарники здесь не объявляются собранными: данный исполнитель не имел локального Godot export runtime/SDK. Цели 60 FPS и 80–100 MB RAM не являются результатом настройки export preset; требуется реальное измерение на целевых устройствах, которое собирается в общей приёмке после Stage 19. Это не блокирует продолжение roadmap и не создаёт промежуточной задачи для владельца.
